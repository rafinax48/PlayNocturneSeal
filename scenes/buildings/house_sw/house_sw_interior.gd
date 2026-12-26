extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const PROP_DIR := "res://assets/buildings/props/"

# One wide open 3-zone workshop facing straight south (+Z) toward HD-2D camera
const ROOM_HALF_W := 6.4
const ROOM_Z_MIN := -3.8
const ROOM_Z_MAX := 3.4

@onready var walk_bounds: Node = $WalkBounds
@onready var camera_config: Node = $CameraConfig

var _tex_cache: Dictionary = {}
var _sconce_flames: Array[Dictionary] = []
var _dust_motes: Array[Dictionary] = []
var _kiln_light: OmniLight3D = null
var _time_elapsed: float = 0.0
var _omni_count: int = 0


func _ready() -> void:
	walk_bounds.set_meta(&"min_xz", Vector2(-ROOM_HALF_W + 0.58, ROOM_Z_MIN + 0.65))
	walk_bounds.set_meta(&"max_xz", Vector2(ROOM_HALF_W - 0.58, ROOM_Z_MAX - 0.52))

	# Frame all 3 craft zones (12.8m wide) cleanly below top HUD & above bottom control bar
	camera_config.set_meta(&"min_cam", Vector2(-0.5, -0.5))
	camera_config.set_meta(&"max_cam", Vector2(0.5, 0.5))
	camera_config.set_meta(&"camera_offset", Vector3(0.0, 13.0, 26.2))
	camera_config.set_meta(&"look_offset", Vector3(0.0, 2.02, -0.82))

	_build_interior()


func _process(delta: float) -> void:
	_time_elapsed += delta
	for entry in _sconce_flames:
		var node := entry["node"] as Node3D
		var phase: float = float(entry["phase"])
		var f: float = 1.0 + 0.09 * sin(_time_elapsed * 6.8 + phase) + 0.05 * cos(_time_elapsed * 11.4 + phase)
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


func _mat_surf(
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
	m.metallic_specular = 0.0 if metallic == 0.0 else 0.55
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission_col
		m.emission_energy_multiplier = emission_energy
	return m


func _build_interior() -> void:
	var room_w: float = ROOM_HALF_W * 2.0
	var room_d: float = ROOM_Z_MAX - ROOM_Z_MIN
	var room_cz: float = (ROOM_Z_MIN + ROOM_Z_MAX) * 0.5

	# Tahap 13D-1: verified 32 px/m plank floor & vertical board walls + refined ~0.5m stone dado
	var floor_mat := _mat_surf("wood_floor_workshop.png", room_w, room_d, Color(0.86, 0.82, 0.78, 1.0), 0.92)
	floor_mat.metallic_specular = 0.0
	var plinth_mat := _mat_surf("stone_foundation_dark.png", room_w + 1.2, 0.9, Color(0.72, 0.74, 0.80, 1.0), 0.92)
	var wall_stone := _mat_surf("stone_knight_exterior.png", room_w, 0.84, Color(0.76, 0.74, 0.72, 1.0), 0.92)
	var wall_planks := _mat_surf("wood_siding_vertical.png", room_w, 1.92, Color(0.94, 0.90, 0.86, 1.0), 0.90)
	var wall_planks_side := _mat_surf("wood_siding_vertical.png", room_d, 1.92, Color(0.92, 0.88, 0.84, 1.0), 0.90)
	var wood_dark := _mat_surf("wood_dark_beams.png", 2.0, 2.0, Color(0.86, 0.82, 0.78, 1.0), 0.86)
	var wood_warm := _mat_surf("wood_floor_warm.png", 2.0, 2.0, Color(0.84, 0.76, 0.68, 1.0), 0.82)
	var brick_mat := _mat_surf("brick_red_oven.png", 2.2, 1.8, Color(0.94, 0.90, 0.88, 1.0), 0.88)

	var rush_mat := _mat_surf("mat_rush_woven.png", 1.2, 0.64, Color(0.76, 0.72, 0.68, 1.0), 0.98, Color.BLACK, 0.0, true)
	rush_mat.metallic = 0.0
	rush_mat.metallic_specular = 0.0

	var rug_mat := _mat_surf("carpet_artisan_crimson.png", 2.7, 1.7, Color(0.92, 0.88, 0.90, 1.0), 0.96, Color.BLACK, 0.0, true)
	rug_mat.metallic = 0.0
	rug_mat.metallic_specular = 0.0

	var win_warm := _mat_surf("window_leaded_glass.png", 1.0, 1.0, Color(0.94, 0.78, 0.56, 1.0), 0.25, Color(0.95, 0.58, 0.20, 1.0), 0.44, true)
	var iron_mat := _mat_solid(Color(0.14, 0.15, 0.19, 1.0), 0.45, 0.68)
	var fire_mat := _mat_solid(Color(1.0, 0.56, 0.16, 1.0), 0.25, 0.0, 0.95, Color(1.0, 0.52, 0.14, 1.0))
	var threshold_mat := _mat_solid(Color(0.22, 0.20, 0.24, 1.0), 0.96, 0.0)
	var clay_dark := _mat_solid(Color(0.08, 0.06, 0.06, 1.0), 0.96, 0.0)

	# 1. Diorama Stone Plinth & Matte 32 px/m Plank Floor
	_add_box(Vector3(room_w + 0.9, 0.64, room_d + 0.9), Vector3(0.0, -0.34, room_cz), plinth_mat)
	_add_box(Vector3(room_w, 0.18, room_d), Vector3(0.0, -0.09, room_cz), floor_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Entrance matte woven doormat inside south door (ExitAnchor z = +3.35)
	_add_box(Vector3(1.22, 0.024, 0.62), Vector3(0.0, 0.012, ROOM_Z_MAX - 0.36), rush_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# 2. Perimeter Cutaway Vertical-Board Walls & Windows + Colliders
	_build_walls(wall_stone, wall_planks, wall_planks_side, wood_dark, iron_mat, threshold_mat, fire_mat, win_warm)

	# 3. Three Distinct Craft Zones (zero cubes/cones for tools, loom, wheel, jars!)
	_build_zone_woodcraft(wood_dark, wood_warm, iron_mat)
	_build_zone_weaving(wood_dark, wood_warm, rug_mat)
	_build_zone_pottery(wall_stone, brick_mat, wood_dark, wood_warm, clay_dark)

	# 4. Warm Iron Wall Sconces & Ceiling Tie Beam accent (rear only, zero character overlap)
	_build_wall_sconce(Vector3(-ROOM_HALF_W + 0.06, 1.38, -0.45), 90.0, iron_mat, fire_mat)
	_build_wall_sconce(Vector3(-1.45, 1.72, ROOM_Z_MIN + 0.06), 0.0, iron_mat, fire_mat)
	_build_wall_sconce(Vector3(1.65, 1.72, ROOM_Z_MIN + 0.06), 0.0, iron_mat, fire_mat)
	_build_wall_sconce(Vector3(5.65, 1.92, ROOM_Z_MIN + 0.06), 0.0, iron_mat, fire_mat)

	# 5. Strictly 3 Room OmniLight3D Shadowless (+ 1 player = 4 max <= 8)
	_add_room_omni(Vector3(-4.25, 2.15, -0.95), Color(1.0, 0.78, 0.46, 1.0), 1.74, 9.2)
	_add_room_omni(Vector3(0.05, 2.20, -1.15), Color(1.0, 0.80, 0.50, 1.0), 1.62, 9.2)
	_kiln_light = _add_room_omni(Vector3(4.55, 1.35, -1.85), Color(1.0, 0.58, 0.22, 1.0), 1.85, 8.5)
	var kiln_flame := get_node_or_null("PotteryKiln/KilnOrganicFlame")
	if kiln_flame != null and _kiln_light != null:
		kiln_flame.set(&"linked_light", _kiln_light)
		kiln_flame.set(&"base_light_energy", 1.78)

	_spawn_dust_sparks()


func _build_walls(
	stone_mat: Material,
	planks_back: Material,
	planks_side: Material,
	wood_dark: Material,
	iron_mat: Material,
	threshold_mat: Material,
	fire_mat: Material,
	win_warm: Material
) -> void:
	var room_w: float = ROOM_HALF_W * 2.0
	var room_d: float = ROOM_Z_MAX - ROOM_Z_MIN
	var room_cz: float = (ROOM_Z_MIN + ROOM_Z_MAX) * 0.5
	var wall_h: float = 2.72

	# North Back Wall (0.80m dark stone wainscot + 1.92m vertical oak boards + top timber cornice)
	_add_box(Vector3(room_w + 0.6, 0.80, 0.36), Vector3(0.0, 0.40, ROOM_Z_MIN - 0.18), stone_mat)
	_add_box(Vector3(room_w + 0.6, 1.92, 0.32), Vector3(0.0, 1.76, ROOM_Z_MIN - 0.18), planks_back)
	_add_box(Vector3(room_w + 0.7, 0.18, 0.42), Vector3(0.0, wall_h + 0.08, ROOM_Z_MIN - 0.16), wood_dark)

	# West & East Side Walls (vertical dark oak boards over dark stone wainscot)
	for sx in [-1.0, 1.0]:
		var wx: float = sx * (ROOM_HALF_W + 0.18)
		_add_box(Vector3(0.36, 0.80, room_d + 0.4), Vector3(wx, 0.40, room_cz), stone_mat)
		_add_box(Vector3(0.32, 1.88, room_d + 0.4), Vector3(wx, 1.74, room_cz), planks_side)
		_add_box(Vector3(0.42, 0.18, room_d + 0.4), Vector3(wx - sx * 0.02, wall_h + 0.04, room_cz), wood_dark)

	# Vertical Oak Pilasters & Horizontal Belt Rail dividing the 3 Craft Bays on Back Wall
	_add_box(Vector3(room_w + 0.4, 0.12, 0.12), Vector3(0.0, 0.84, ROOM_Z_MIN - 0.02), wood_dark)
	for px in [-ROOM_HALF_W + 0.05, -2.15, 2.15, ROOM_HALF_W - 0.05]:
		_add_box(Vector3(0.22, wall_h, 0.18), Vector3(px, wall_h * 0.5, ROOM_Z_MIN - 0.03), wood_dark)

	# Two Recessed Diamond-Mullioned Warm Windows on Back Wall (West Woodcraft Bay & East Pottery Bay)
	_build_window(Vector3(-3.30, 1.68, ROOM_Z_MIN + 0.01), Vector2(0.84, 0.84), wood_dark, iron_mat, win_warm)
	_build_window(Vector3(3.15, 1.68, ROOM_Z_MIN + 0.01), Vector2(0.84, 0.84), wood_dark, iron_mat, win_warm)

	# Low South Cutaway Wall (0.42m tall so zero character occlusion) + Centered Exit Doorway at x = 0.0
	var wing_w: float = ROOM_HALF_W - 1.05
	var wing_cx: float = 1.05 + wing_w * 0.5
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(wing_w + 0.2, 0.40, 0.30), Vector3(sx * wing_cx, 0.20, ROOM_Z_MAX + 0.15), stone_mat)
		_add_box(Vector3(wing_w + 0.3, 0.08, 0.36), Vector3(sx * wing_cx, 0.44, ROOM_Z_MAX + 0.15), wood_dark)
		_add_box(Vector3(0.20, 0.82, 0.30), Vector3(sx * 1.02, 0.41, ROOM_Z_MAX + 0.14), wood_dark)
		_add_mini_lantern(Vector3(sx * 1.02, 0.90, ROOM_Z_MAX + 0.14), iron_mat, fire_mat)

	# Stone Threshold Sill outside Doorway
	_add_box(Vector3(1.88, 0.05, 0.36), Vector3(0.0, 0.025, ROOM_Z_MAX + 0.16), threshold_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Airtight Perimeter Physics Colliders
	_add_collider(Vector3(room_w + 1.2, 3.0, 0.7), Vector3(0.0, 1.5, ROOM_Z_MIN - 0.35))
	_add_collider(Vector3(0.7, 3.0, room_d + 1.0), Vector3(-ROOM_HALF_W - 0.35, 1.5, room_cz))
	_add_collider(Vector3(0.7, 3.0, room_d + 1.0), Vector3(ROOM_HALF_W + 0.35, 1.5, room_cz))
	_add_collider(Vector3(room_w + 1.2, 3.0, 0.7), Vector3(0.0, 1.5, ROOM_Z_MAX + 0.35))


func _build_zone_woodcraft(wood_dark: Material, wood_warm: Material, iron_mat: Material) -> void:
	# 1. Rear Carpenter Workbench (Meja Tukang) at x = -4.25, z = -2.25
	var rear_wb := Vector3(-4.25, 0.0, -2.25)
	_build_carpenter_table(rear_wb, 2.05, 0.84, 0.78, wood_warm, wood_dark, iron_mat)
	_add_prop_sprite("prop_craft_wood_tools.png", rear_wb + Vector3(-0.35, 0.82, 0.04), 0.50, "bottom", true, Color(0.95, 0.94, 0.92, 1.0))
	_add_box(Vector3(0.95, 0.05, 0.24), rear_wb + Vector3(0.45, 0.84, -0.05), wood_warm, Vector3(0.0, 8.0, 0.0))

	# 2. Front Carpenter Workbench at x = -4.55, z = +0.55 + Wood Stool beside it
	var front_wb := Vector3(-4.55, 0.0, 0.55)
	_build_carpenter_table(front_wb, 1.75, 0.76, 0.72, wood_warm, wood_dark, iron_mat)
	_add_prop_sprite("prop_craft_wood_tools.png", front_wb + Vector3(-0.18, 0.76, 0.04), 0.46, "bottom", true, Color(0.95, 0.94, 0.92, 1.0))
	_add_prop_sprite("prop_craft_stool.png", Vector3(-3.18, 0.0, 0.88), 0.56, "bottom", true, Color(0.94, 0.92, 0.90, 1.0))
	_add_collider(Vector3(0.54, 0.7, 0.54), Vector3(-3.18, 0.35, 0.88))

	# 3. Wall-Mounted Chisel & Mallet Rack (Rak Pahat) & Hand Saw (Gergaji) cleanly readable on North & West Walls
	_add_prop_sprite("prop_craft_chisel_rack.png", Vector3(-5.08, 1.68, ROOM_Z_MIN + 0.08), 0.72, "center", false, Color(0.96, 0.94, 0.92, 1.0))
	_add_prop_sprite("prop_craft_handsaw.png", Vector3(-4.18, 2.02, ROOM_Z_MIN + 0.08), 0.72, "top", false, Color(0.96, 0.94, 0.92, 1.0))
	var saw_west := _add_prop_sprite("prop_craft_handsaw.png", Vector3(-ROOM_HALF_W + 0.14, 1.92, -1.95), 0.74, "top", false, Color(0.95, 0.93, 0.91, 1.0))
	if saw_west != null:
		saw_west.rotation_degrees = Vector3(0.0, 48.0, 0.0)

	# 4. Stacked Sawn Lumber Planks & Barrels of Cut Dowels along West Wall
	_add_prop_sprite("prop_craft_lumber_barrel.png", Vector3(-5.82, 0.0, 1.95), 0.96, "bottom", true, Color(0.96, 0.94, 0.92, 1.0))
	_add_prop_sprite("prop_craft_lumber_barrel.png", Vector3(-5.82, 0.0, -0.75), 0.88, "bottom", true, Color(0.95, 0.93, 0.90, 1.0))
	_add_collider(Vector3(0.75, 1.1, 0.75), Vector3(-5.82, 0.55, 1.95))
	_add_collider(Vector3(0.75, 1.1, 0.75), Vector3(-5.82, 0.55, -0.75))
	# Stacked timber beams near west wall & sawn front-left floor planks
	for li in range(3):
		_add_box(Vector3(0.22, 0.14, 1.75), Vector3(-5.78, 0.07 + float(li) * 0.14, -2.25), wood_warm)
	_add_collider(Vector3(0.55, 0.8, 1.90), Vector3(-5.78, 0.4, -2.25))
	for pi in range(2):
		_add_box(Vector3(1.18, 0.07, 0.24), Vector3(-4.58, 0.035 + float(pi) * 0.07, 2.15), wood_warm, Vector3(0.0, 4.0 * float(pi), 0.0))
	# Tahap 15A anti-slop wear: sawdust/shavings scattered beside carpenter bench + clay smudge toward pottery bay
	var sawdust := _mat_solid(Color(0.58, 0.47, 0.30, 1.0), 0.95)
	var clay_smudge := _mat_solid(Color(0.38, 0.25, 0.19, 1.0), 0.96)
	for sd in [Vector3(-4.20, 0.012, 1.12), Vector3(-3.76, 0.012, 1.24), Vector3(-4.62, 0.012, 1.30), Vector3(-3.94, 0.012, 0.12)]:
		_add_box(Vector3(0.14, 0.012, 0.08), sd, sawdust, Vector3(0.0, sd.x * 42.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.62, 0.010, 0.44), Vector3(3.05, 0.012, -0.58), clay_smudge, Vector3(0.0, -16.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _build_zone_weaving(wood_dark: Material, wood_warm: Material, rug_mat: Material) -> void:
	# 1. Tall Fabric Rolls Shelf Rack (Rak Gulungan Kain) at Back-Left of Weaving Bay
	_add_prop_sprite("prop_craft_fabric_rolls.png", Vector3(-1.55, 0.0, -2.95), 1.52, "bottom", true, Color(0.94, 0.92, 0.95, 1.0))
	_add_collider(Vector3(1.10, 1.5, 0.75), Vector3(-1.55, 0.75, -2.95))

	# 2. Upright Medieval Wooden Loom (Alat Tenun) at Center-Back (beside Mira at x = +0.95, z = -1.75)
	_add_prop_sprite("prop_craft_loom.png", Vector3(-0.22, 0.0, -2.45), 1.92, "bottom", false, Color(0.96, 0.94, 0.92, 1.0))
	_add_collider(Vector3(1.38, 1.8, 0.88), Vector3(-0.22, 0.9, -2.45))

	# 3. Woven Baskets of Textile Bolts flanking Loom & Shelves
	_add_prop_sprite("prop_craft_fabric_basket.png", Vector3(-1.82, 0.0, -1.72), 0.76, "bottom", true, Color(0.95, 0.93, 0.95, 1.0))
	_add_prop_sprite("prop_craft_fabric_basket.png", Vector3(1.72, 0.0, -2.25), 0.74, "bottom", true, Color(0.95, 0.93, 0.95, 1.0))
	_add_collider(Vector3(0.68, 0.8, 0.68), Vector3(-1.82, 0.4, -1.72))
	_add_collider(Vector3(0.68, 0.8, 0.68), Vector3(1.72, 0.4, -2.25))

	# 4. Center Woven Crimson Rug & Textile Display Table (leaves >= 1.5m walkable aisles all around!)
	var tbl_pos := Vector3(0.0, 0.0, 0.35)
	_add_box(Vector3(2.65, 0.022, 1.65), tbl_pos + Vector3(0.0, 0.011, 0.0), rug_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(1.52, 0.56, 0.72), tbl_pos + Vector3(0.0, 0.28, 0.0), wood_dark)
	_add_box(Vector3(1.66, 0.08, 0.82), tbl_pos + Vector3(0.0, 0.60, 0.0), wood_warm)
	# Draped woven gold-trimmed crimson runner (using textured carpet_artisan_crimson, zero flat box) & folded cloth bolt
	_add_box(Vector3(0.62, 0.03, 0.86), tbl_pos + Vector3(0.18, 0.65, 0.0), rug_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_prop_sprite("prop_craft_porch_cloth_stool.png", tbl_pos + Vector3(-0.48, 0.64, 0.02), 0.44, "bottom", true, Color(0.95, 0.93, 0.96, 1.0))
	_add_collider(Vector3(1.72, 1.0, 0.92), tbl_pos + Vector3(0.0, 0.5, 0.0))


func _build_zone_pottery(stone_mat: Material, brick_mat: Material, wood_dark: Material, wood_warm: Material, clay_dark: Material) -> void:
	# 1. Domed Brick Pottery Kiln (Tungku Gerabah) at Back-Right Corner (x = +5.15, z = -2.72)
	var kiln := Node3D.new()
	kiln.name = "PotteryKiln"
	kiln.position = Vector3(5.15, 0.0, -2.72)
	add_child(kiln)

	# Stone hearth base apron + smooth domed red-brick oven + chimney stack + dark recessed firebox
	_add_child_box(kiln, Vector3(1.52, 0.20, 1.28), Vector3(0.0, 0.10, 0.05), stone_mat)
	_add_child_cyl(kiln, 0.66, 0.68, Vector3(0.0, 0.54, 0.0), brick_mat)
	var dome_mi := MeshInstance3D.new()
	var dome_sph := SphereMesh.new()
	dome_sph.radius = 0.64
	dome_sph.height = 0.96
	dome_sph.radial_segments = 16
	dome_sph.rings = 8
	dome_mi.mesh = dome_sph
	dome_mi.material_override = brick_mat
	dome_mi.position = Vector3(0.0, 0.94, 0.0)
	dome_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	kiln.add_child(dome_mi)
	_add_child_cyl(kiln, 0.20, 0.46, Vector3(0.0, 1.56, -0.04), brick_mat)
	_add_child_box(kiln, Vector3(0.50, 0.08, 0.50), Vector3(0.0, 1.82, -0.04), stone_mat)
	# Recessed dark arched firebox mouth facing camera
	_add_child_box(kiln, Vector3(0.76, 0.58, 0.26), Vector3(0.0, 0.46, 0.52), brick_mat)
	_add_child_box(kiln, Vector3(0.58, 0.46, 0.16), Vector3(0.0, 0.40, 0.59), clay_dark, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Requirement 4: Shared LayeredOrganicFlame seated cleanly inside front kiln opening (z = 0.69)!
	var kiln_flame := LayeredOrganicFlame.new()
	kiln_flame.name = "KilnOrganicFlame"
	kiln_flame.position = Vector3(0.0, 0.20, 0.69)
	kiln_flame.configure(0.70, 0.54, 0.62, false, null, 1.85)
	kiln.add_child(kiln_flame)
	_add_collider(Vector3(1.62, 1.8, 1.42), Vector3(5.15, 0.9, -2.72))

	# 2. Rear Pottery Bench & Wall Shelf with Half-Finished Clay Jars (x = +3.35, z = -3.05)
	var pot_bench := Vector3(3.35, 0.0, -3.05)
	_add_box(Vector3(1.42, 0.08, 0.68), pot_bench + Vector3(0.0, 0.72, 0.0), wood_warm)
	for lx in [-0.58, 0.58]:
		for lz in [-0.24, 0.24]:
			_add_box(Vector3(0.09, 0.70, 0.09), pot_bench + Vector3(lx, 0.35, lz), wood_dark)
	_add_box(Vector3(1.26, 0.06, 0.54), pot_bench + Vector3(0.0, 0.24, 0.0), wood_dark)
	_add_prop_sprite("prop_craft_jars_group.png", pot_bench + Vector3(0.0, 0.76, 0.04), 0.46, "bottom", false, Color(0.95, 0.93, 0.91, 1.0))
	_add_collider(Vector3(1.50, 1.1, 0.78), pot_bench + Vector3(0.0, 0.55, 0.0))

	# Upper rear pottery wall shelf
	_add_box(Vector3(1.30, 0.07, 0.36), Vector3(3.35, 1.54, ROOM_Z_MIN + 0.20), wood_warm)
	_add_prop_sprite("prop_craft_jars_group.png", Vector3(3.35, 1.58, ROOM_Z_MIN + 0.24), 0.42, "bottom", false, Color(0.94, 0.92, 0.90, 1.0))

	# 3. Potter's Wheel (Roda Tembikar) & Water Bucket in Front-Right Pottery Zone
	var wheel_pos := Vector3(3.78, 0.0, 0.65)
	_add_prop_sprite("prop_craft_potter_wheel.png", wheel_pos, 1.18, "bottom", true, Color(0.96, 0.94, 0.92, 1.0))
	_add_collider(Vector3(1.05, 1.1, 0.95), wheel_pos + Vector3(0.0, 0.55, 0.0))

	_add_prop_sprite("prop_craft_water_bucket.png", Vector3(2.68, 0.0, 1.18), 0.64, "bottom", true, Color(0.95, 0.94, 0.96, 1.0))
	_add_collider(Vector3(0.58, 0.65, 0.58), Vector3(2.68, 0.32, 1.18))

	# 4. East Drying Rack & Floor Clusters of Unfired Clay Jars
	var east_shelf := Vector3(5.82, 0.0, 0.55)
	_add_box(Vector3(0.56, 0.07, 1.85), east_shelf + Vector3(0.0, 0.64, 0.0), wood_warm)
	_add_box(Vector3(0.56, 0.07, 1.85), east_shelf + Vector3(0.0, 1.24, 0.0), wood_warm)
	for sz in [-0.78, 0.78]:
		_add_box(Vector3(0.48, 1.28, 0.09), east_shelf + Vector3(0.0, 0.64, sz), wood_dark)
	_add_prop_sprite("prop_craft_jars_group.png", east_shelf + Vector3(-0.04, 0.68, -0.35), 0.42, "bottom", true, Color(0.95, 0.93, 0.91, 1.0))
	_add_prop_sprite("prop_craft_jars_tall.png", east_shelf + Vector3(-0.04, 1.28, 0.25), 0.54, "bottom", true, Color(0.95, 0.93, 0.91, 1.0))
	_add_collider(Vector3(0.68, 1.35, 1.95), east_shelf + Vector3(0.0, 0.68, 0.0))

	_add_prop_sprite("prop_craft_jars_tall.png", Vector3(2.52, 0.0, -2.05), 0.78, "bottom", true, Color(0.94, 0.92, 0.90, 1.0))
	_add_prop_sprite("prop_craft_jars_group.png", Vector3(5.38, 0.0, 2.38), 0.62, "bottom", true, Color(0.94, 0.92, 0.90, 1.0))
	_add_collider(Vector3(0.75, 0.75, 0.68), Vector3(2.52, 0.38, -2.05))
	_add_collider(Vector3(0.78, 0.65, 0.68), Vector3(5.38, 0.32, 2.38))


func _build_carpenter_table(pos: Vector3, w: float, h: float, d: float, top_mat: Material, leg_mat: Material, iron_mat: Material) -> void:
	_add_box(Vector3(w, 0.10, d), pos + Vector3(0.0, h - 0.05, 0.0), top_mat)
	for lx in [-w * 0.40, w * 0.40]:
		for lz in [-d * 0.36, d * 0.36]:
			_add_box(Vector3(0.11, h - 0.08, 0.11), pos + Vector3(lx, (h - 0.08) * 0.5, lz), leg_mat)
	_add_box(Vector3(w * 0.78, 0.07, d * 0.68), pos + Vector3(0.0, 0.22, 0.0), leg_mat)
	# Steel bench vise on front-left corner
	_add_box(Vector3(0.16, 0.14, 0.10), pos + Vector3(-w * 0.36, h - 0.10, d * 0.52), iron_mat)
	_add_collider(Vector3(w + 0.08, h + 0.2, d + 0.08), pos + Vector3(0.0, h * 0.5, 0.0))


func _build_window(pos: Vector3, sz: Vector2, frame_mat: Material, iron_mat: Material, win_mat: Material) -> void:
	_add_box(Vector3(sz.x, sz.y, 0.03), pos, win_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.08, sz.y + 0.10, 0.12), pos + Vector3(-sz.x * 0.5 - 0.03, 0.0, 0.04), frame_mat)
	_add_box(Vector3(0.08, sz.y + 0.10, 0.12), pos + Vector3(sz.x * 0.5 + 0.03, 0.0, 0.04), frame_mat)
	_add_box(Vector3(sz.x + 0.16, 0.08, 0.14), pos + Vector3(0.0, sz.y * 0.5 + 0.03, 0.05), frame_mat)
	_add_box(Vector3(sz.x + 0.20, 0.09, 0.16), pos + Vector3(0.0, -sz.y * 0.5 - 0.04, 0.06), frame_mat)
	_add_box(Vector3(0.035, sz.y, 0.04), pos + Vector3(0.0, 0.0, 0.03), iron_mat)
	_add_box(Vector3(sz.x, 0.035, 0.04), pos + Vector3(0.0, 0.0, 0.03), iron_mat)


func _build_wall_sconce(pos: Vector3, yaw_deg: float, iron_mat: Material, fire_mat: Material) -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	add_child(h)
	_add_child_box(h, Vector3(0.06, 0.22, 0.05), Vector3(0.0, 0.0, 0.02), iron_mat)
	_add_child_box(h, Vector3(0.05, 0.05, 0.16), Vector3(0.0, 0.08, 0.09), iron_mat)
	var fl := _add_child_cyl(h, 0.048, 0.13, Vector3(0.0, 0.14, 0.16), fire_mat, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_sconce_flames.append({"node": fl, "phase": pos.x * 1.1 + pos.z})
	_add_child_box(h, Vector3(0.14, 0.04, 0.14), Vector3(0.0, 0.22, 0.16), iron_mat)


func _add_mini_lantern(pos: Vector3, iron_mat: Material, glass_mat: Material) -> void:
	_add_box(Vector3(0.18, 0.04, 0.18), pos + Vector3(0.0, 0.02, 0.0), iron_mat)
	var core := _add_cylinder(0.055, 0.14, pos + Vector3(0.0, 0.11, 0.0), glass_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_sconce_flames.append({"node": core, "phase": pos.x * 1.4 + pos.z})
	_add_box(Vector3(0.20, 0.045, 0.20), pos + Vector3(0.0, 0.20, 0.0), iron_mat)


func _add_prop_sprite(fname: String, pos: Vector3, height_m: float, anchor_mode: String = "bottom", billboard_y: bool = false, tint: Color = Color.WHITE) -> Sprite3D:
	var tex := _load_tex(PROP_DIR + fname)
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
	add_child(sp)
	return sp


func _add_room_omni(pos: Vector3, col: Color, energy: float, light_range: float) -> OmniLight3D:
	if _omni_count >= 3:
		return null
	var light := BuildingStandards.configure_shadowless_omni(pos, col, energy, light_range, 1.25)
	add_child(light)
	_omni_count += 1
	return light


func _spawn_dust_sparks() -> void:
	var spark_mat := _mat_solid(Color(1.0, 0.86, 0.52, 0.88), 0.2, 0.0, 1.15, Color(1.0, 0.78, 0.36))
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var q := QuadMesh.new()
	q.size = Vector2(0.045, 0.045)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4912
	for _i in range(12):
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = spark_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bp := Vector3(rng.randf_range(-5.5, 5.5), rng.randf_range(0.75, 2.25), rng.randf_range(-3.1, 2.4))
		mi.position = bp
		add_child(mi)
		_dust_motes.append({"node": mi, "base": bp, "phase": rng.randf_range(0.0, TAU)})


func _add_child_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = cast_mode
	parent.add_child(mi)
	return mi


func _add_child_cyl(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material, cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 14
	mi.mesh = cyl
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = cast_mode
	parent.add_child(mi)
	return mi


func _add_box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var mi := _add_child_box(self, size, pos, mat, cast_mode)
	mi.rotation_degrees = rot_deg
	return mi


func _add_cylinder(radius: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var mi := _add_child_cyl(self, radius, height, pos, mat, cast_mode)
	mi.rotation_degrees = rot_deg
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
