extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const CREST_PATH := "res://assets/buildings/props/sign_guild_crest.png"

# Straight-facing T-Plan Interior (facing +Z south toward camera)
# Wide Hall:  x = -7.2..+7.2 (14.4m), z = -4.6..+1.6 (6.2m)
# South Foyer: x = -2.4..+2.4 (4.8m), z = +1.6..+4.6 (3.0m)
const HALL_HALF_W := 7.2
const HALL_Z_MIN := -4.6
const HALL_Z_MID := 1.6
const FOYER_HALF_W := 2.4
const FOYER_Z_MAX := 4.6

@onready var walk_bounds: Node = $WalkBounds
@onready var camera_config: Node = $CameraConfig

var _tex_cache: Dictionary = {}
var _animated_flames: Array[Dictionary] = []
var _dust_motes: Array[Dictionary] = []
var _time_elapsed: float = 0.0
var _omni_count: int = 0


func _ready() -> void:
	walk_bounds.set_meta(&"min_xz", Vector2(-HALL_HALF_W + 0.65, HALL_Z_MIN + 0.72))
	walk_bounds.set_meta(&"max_xz", Vector2(HALL_HALF_W - 0.65, FOYER_Z_MAX - 0.55))

	camera_config.set_meta(&"min_cam", Vector2(-2.2, -1.5))
	camera_config.set_meta(&"max_cam", Vector2(2.2, 1.5))
	camera_config.set_meta(&"camera_offset", Vector3(0.0, 9.6, 16.6))
	camera_config.set_meta(&"look_offset", Vector3(0.0, 1.35, -1.15))

	_build_interior()


func _process(delta: float) -> void:
	_time_elapsed += delta
	for entry in _animated_flames:
		var node := entry["node"] as Node3D
		var phase: float = float(entry["phase"])
		var base_scale: float = float(entry["scale"])
		var f: float = 1.0 + 0.11 * sin(_time_elapsed * 7.2 + phase) + 0.06 * cos(_time_elapsed * 12.1 + phase * 1.4)
		node.scale = Vector3(f, f * 1.15, f)

	for mote in _dust_motes:
		var m_node := mote["node"] as Node3D
		var base_pos := mote["base"] as Vector3
		var phase: float = float(mote["phase"])
		m_node.position = base_pos + Vector3(
			sin(_time_elapsed * 0.6 + phase) * 0.22,
			sin(_time_elapsed * 0.9 + phase * 1.3) * 0.16,
			cos(_time_elapsed * 0.5 + phase * 0.8) * 0.18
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


func _mat_surf(fname: String, surf_w: float, surf_h: float, tint: Color = Color.WHITE, roughness: float = 0.86, emission: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var tex := _load_tex(TEX_DIR + fname)
	var uvs := BuildingStandards.uv_scale_for_surface(surf_w, surf_h, 64.0)
	return BuildingStandards.make_nearest_material(tex, null, tint, uvs, roughness, emission_energy > 0.0, emission, emission_energy)


func _mat_solid(col: Color, roughness: float = 0.85, metallic: float = 0.0, emission_energy: float = 0.0, emission_col: Color = Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	m.metallic = metallic
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission_col
		m.emission_energy_multiplier = emission_energy
	return m


func _build_interior() -> void:
	var floor_hall_mat := _mat_surf("wood_floor_warm.png", HALL_HALF_W * 2.0, HALL_Z_MID - HALL_Z_MIN, Color.WHITE, 0.82)
	var floor_foyer_mat := _mat_surf("wood_floor_warm.png", FOYER_HALF_W * 2.0, FOYER_Z_MAX - HALL_Z_MID, Color.WHITE, 0.82)
	var plinth_mat := _mat_surf("stone_foundation_dark.png", 16.0, 1.0, Color(0.75, 0.75, 0.80, 1.0), 0.92)
	var wall_stone := _mat_surf("stone_foundation_dark.png", 6.0, 2.4, Color.WHITE, 0.88)
	var plaster_mat := _mat_surf("plaster_aged_cream.png", 4.0, 1.8, Color(0.92, 0.88, 0.82, 1.0), 0.88)
	var wood_dark := _mat_surf("wood_dark_beams.png", 2.0, 2.0, Color.WHITE, 0.84)
	var wood_warm := _mat_surf("wood_floor_warm.png", 2.0, 2.0, Color(0.95, 0.88, 0.78, 1.0), 0.78)
	var brick_mat := _mat_surf("brick_red_oven.png", 2.4, 1.6, Color.WHITE, 0.88)
	var rug_mat := _mat_surf("carpet_guild_purple.png", 2.0, 2.0, Color.WHITE, 0.95)
	var win_mat := _mat_surf("window_leaded_glass.png", 2.0, 2.0, Color(0.84, 0.70, 0.48, 1.0), 0.25, Color(0.95, 0.56, 0.18, 1.0), 0.45)

	var iron_mat := _mat_solid(Color(0.15, 0.15, 0.19, 1.0), 0.45, 0.72)
	var gold_mat := _mat_solid(Color(0.78, 0.62, 0.30, 1.0), 0.36, 0.58)
	var parchment_mat := _mat_solid(Color(0.68, 0.58, 0.42, 1.0), 0.90)
	var wax_red := _mat_solid(Color(0.58, 0.14, 0.18, 1.0), 0.55)
	var fire_mat := _mat_solid(Color(1.0, 0.46, 0.12, 1.0), 0.3, 0.0, 1.05, Color(1.0, 0.44, 0.10, 1.0))
	var leather_mat := _mat_solid(Color(0.42, 0.24, 0.14, 1.0), 0.82)
	var ivory_mat := _mat_solid(Color(0.84, 0.80, 0.70, 1.0), 0.65)
	var green_wool := _mat_solid(Color(0.28, 0.38, 0.24, 1.0), 0.90)

	var hall_d: float = HALL_Z_MID - HALL_Z_MIN
	var hall_cz: float = (HALL_Z_MIN + HALL_Z_MID) * 0.5
	var foyer_d: float = FOYER_Z_MAX - HALL_Z_MID
	var foyer_cz: float = (HALL_Z_MID + FOYER_Z_MAX) * 0.5

	# 1. Straight-Facing T-Plan Diorama Plinth & Warm Plank Floor (exact 32 px/m)
	_add_box(Vector3(HALL_HALF_W * 2.0 + 1.4, 0.68, hall_d + 1.0), Vector3(0.0, -0.36, hall_cz), plinth_mat)
	_add_box(Vector3(FOYER_HALF_W * 2.0 + 1.4, 0.68, foyer_d + 1.0), Vector3(0.0, -0.36, foyer_cz), plinth_mat)
	_add_box(Vector3(HALL_HALF_W * 2.0, 0.20, hall_d), Vector3(0.0, -0.10, hall_cz), floor_hall_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(FOYER_HALF_W * 2.0, 0.20, foyer_d), Vector3(0.0, -0.10, foyer_cz), floor_foyer_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Woven Muted-Purple & Gold Guild Rugs in foyer & right seating zone (NOT plain solid color)
	_add_box(Vector3(2.2, 0.02, 2.4), Vector3(0.0, 0.01, 2.2), rug_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(4.2, 0.02, 3.6), Vector3(4.65, 0.01, -1.2), rug_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(2.4, 0.02, 2.4), Vector3(-4.8, 0.01, -1.2), rug_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# 2. T-Plan Cutaway Walls & Airtight Colliders (Low front walls so Kuroha is NEVER blocked)
	_build_t_walls(wall_stone, plaster_mat, wood_dark, gold_mat, iron_mat)

	# 3. Back Wall Fireplace + Twin Curved Ivory Horn Trophy + Firewood + Hearth Glow
	_build_fireplace_and_trophy(wall_stone, brick_mat, wood_dark, iron_mat, fire_mat, ivory_mat)

	# 4. Mission Board on Back Wall, LEFT of Fireplace (x = -3.85, z = -4.40)
	_build_mission_board(Vector3(-3.85, 1.82, HALL_Z_MIN + 0.16), wood_dark, wood_warm, parchment_mat, wax_red, gold_mat)

	# 5. Back-Right Leaded Window + Side Windows (keeps interior warm and moonlit)
	_build_interior_window(Vector3(3.85, 1.98, HALL_Z_MIN + 0.06), Vector2(1.45, 1.25), wood_dark, win_mat, 0.0)
	_build_interior_window(Vector3(-HALL_HALF_W + 0.06, 1.98, -1.8), Vector2(1.25, 1.20), wood_dark, win_mat, 90.0)
	_build_interior_window(Vector3(HALL_HALF_W - 0.06, 1.98, -1.8), Vector2(1.25, 1.20), wood_dark, win_mat, -90.0)

	# 6. High Rear Timber Rafters & Hanging Iron Chandelier (strictly z <= -3.35, NEVER covers Kuroha/Aldric)
	_build_rear_beams_and_chandelier(wood_dark, iron_mat, parchment_mat, fire_mat)

	# 7. Receptionist Counter (z = -1.45) leaving 1.1m space behind for Aldric (z = -2.55)
	_build_reception_counter(wood_dark, wood_warm, gold_mat, parchment_mat, iron_mat, fire_mat)

	# 8. Left Wing: Adventurer Gear, Travel Backpacks, Oak Chest, Crates & Guild Crest
	_build_left_gear_wing(wood_dark, wood_warm, leather_mat, green_wool, gold_mat, rug_mat)

	# 9. Right Wing: Two Oak Adventurer Gathering Tables, Benches, Tankard Mugs & Lanterns
	_build_right_tables_wing(wood_warm, wood_dark, iron_mat, gold_mat, fire_mat, parchment_mat)

	# 10. Strict <= 4 Shadowless OmniLight3D Budget (3 room lights + 1 player lantern = 4 max)
	_add_room_omni(Vector3(0.0, 1.65, -3.05), Color(1.0, 0.58, 0.24, 1.0), 1.65, 8.5)
	_add_room_omni(Vector3(-4.2, 2.15, -2.1), Color(1.0, 0.72, 0.36, 1.0), 1.25, 7.5)
	_add_room_omni(Vector3(4.5, 2.15, -1.4), Color(1.0, 0.72, 0.36, 1.0), 1.25, 7.5)

	# 11. Subtle Warm Hearth Dust Sparks
	_spawn_dust_sparks()


func _build_t_walls(stone_mat: Material, plaster_mat: Material, wood_mat: Material, gold_mat: Material, iron_mat: Material) -> void:
	var full_w: float = HALL_HALF_W * 2.0
	var hall_d: float = HALL_Z_MID - HALL_Z_MIN
	var hall_cz: float = (HALL_Z_MIN + HALL_Z_MID) * 0.5
	var foyer_d: float = FOYER_Z_MAX - HALL_Z_MID
	var foyer_cz: float = (HALL_Z_MID + FOYER_Z_MAX) * 0.5

	# North Back Wall (3.4m tall: stone lower + cream plaster upper + oak pilasters & cornice)
	_add_box(Vector3(full_w + 0.8, 1.45, 0.40), Vector3(0.0, 0.725, HALL_Z_MIN - 0.20), stone_mat)
	_add_box(Vector3(full_w + 0.8, 1.95, 0.36), Vector3(0.0, 2.425, HALL_Z_MIN - 0.20), plaster_mat)
	_add_box(Vector3(full_w + 0.9, 0.22, 0.46), Vector3(0.0, 3.44, HALL_Z_MIN - 0.16), wood_mat)

	# West & East Wing Walls (3.1m tall cutaway)
	_add_box(Vector3(0.40, 1.40, hall_d + 0.4), Vector3(-HALL_HALF_W - 0.20, 0.70, hall_cz), stone_mat)
	_add_box(Vector3(0.36, 1.70, hall_d + 0.4), Vector3(-HALL_HALF_W - 0.20, 2.25, hall_cz), plaster_mat)
	_add_box(Vector3(0.40, 1.40, hall_d + 0.4), Vector3(HALL_HALF_W + 0.20, 0.70, hall_cz), stone_mat)
	_add_box(Vector3(0.36, 1.70, hall_d + 0.4), Vector3(HALL_HALF_W + 0.20, 2.25, hall_cz), plaster_mat)

	# Oak vertical pilasters along North & side corners
	var pil_xs: Array[float] = [-HALL_HALF_W, -4.8, -1.6, 1.6, 4.8, HALL_HALF_W]
	for px in pil_xs:
		_add_box(Vector3(0.26, 3.4, 0.22), Vector3(px, 1.70, HALL_Z_MIN - 0.04), wood_mat)

	# Low Front Cutaway Walls along South Wings (0.48m tall so nothing blocks Kuroha)
	var wing_span: float = HALL_HALF_W - FOYER_HALF_W
	var wing_cx: float = FOYER_HALF_W + wing_span * 0.5
	_add_box(Vector3(wing_span + 0.3, 0.46, 0.34), Vector3(-wing_cx, 0.23, HALL_Z_MID + 0.17), stone_mat)
	_add_box(Vector3(wing_span + 0.3, 0.46, 0.34), Vector3(wing_cx, 0.23, HALL_Z_MID + 0.17), stone_mat)
	_add_box(Vector3(wing_span + 0.4, 0.08, 0.40), Vector3(-wing_cx, 0.49, HALL_Z_MID + 0.17), wood_mat)
	_add_box(Vector3(wing_span + 0.4, 0.08, 0.40), Vector3(wing_cx, 0.49, HALL_Z_MID + 0.17), wood_mat)

	# Low Foyer Side Cutaway Walls (x = +-2.4, z = 1.6..4.6, height = 0.48m)
	_add_box(Vector3(0.34, 0.46, foyer_d + 0.3), Vector3(-FOYER_HALF_W - 0.17, 0.23, foyer_cz), stone_mat)
	_add_box(Vector3(0.34, 0.46, foyer_d + 0.3), Vector3(FOYER_HALF_W + 0.17, 0.23, foyer_cz), stone_mat)
	_add_box(Vector3(0.40, 0.08, foyer_d + 0.4), Vector3(-FOYER_HALF_W - 0.17, 0.49, foyer_cz), wood_mat)
	_add_box(Vector3(0.40, 0.08, foyer_d + 0.4), Vector3(FOYER_HALF_W + 0.17, 0.49, foyer_cz), wood_mat)

	# Low Foyer South Exit Cutaway & Threshold Doorway (sealed behind ExitAnchor)
	_add_box(Vector3(1.5, 0.46, 0.34), Vector3(-1.75, 0.23, FOYER_Z_MAX + 0.17), stone_mat)
	_add_box(Vector3(1.5, 0.46, 0.34), Vector3(1.75, 0.23, FOYER_Z_MAX + 0.17), stone_mat)
	_add_box(Vector3(0.24, 1.05, 0.34), Vector3(-1.05, 0.525, FOYER_Z_MAX + 0.15), wood_mat)
	_add_box(Vector3(0.24, 1.05, 0.34), Vector3(1.05, 0.525, FOYER_Z_MAX + 0.15), wood_mat)
	_add_box(Vector3(1.9, 0.04, 0.38), Vector3(0.0, 0.02, FOYER_Z_MAX + 0.15), gold_mat)

	# Two low framed foyer lanterns beside exit jambs (crafted iron, NOT glowing orbs)
	_add_mini_lantern(Vector3(-1.05, 1.16, FOYER_Z_MAX + 0.15), iron_mat, _mat_solid(Color(1.0, 0.62, 0.22), 0.3, 0.0, 0.85, Color(1.0, 0.56, 0.18)))
	_add_mini_lantern(Vector3(1.05, 1.16, FOYER_Z_MAX + 0.15), iron_mat, _mat_solid(Color(1.0, 0.62, 0.22), 0.3, 0.0, 0.85, Color(1.0, 0.56, 0.18)))

	# Airtight T-Plan Perimeter Physics Colliders
	_add_collider(Vector3(full_w + 1.2, 3.4, 0.8), Vector3(0.0, 1.7, HALL_Z_MIN - 0.4))
	_add_collider(Vector3(0.8, 3.4, hall_d + 1.2), Vector3(-HALL_HALF_W - 0.4, 1.7, hall_cz))
	_add_collider(Vector3(0.8, 3.4, hall_d + 1.2), Vector3(HALL_HALF_W + 0.4, 1.7, hall_cz))
	_add_collider(Vector3(wing_span + 0.8, 3.4, 0.8), Vector3(-wing_cx, 1.7, HALL_Z_MID + 0.4))
	_add_collider(Vector3(wing_span + 0.8, 3.4, 0.8), Vector3(wing_cx, 1.7, HALL_Z_MID + 0.4))
	_add_collider(Vector3(0.8, 3.4, foyer_d + 0.8), Vector3(-FOYER_HALF_W - 0.4, 1.7, foyer_cz))
	_add_collider(Vector3(0.8, 3.4, foyer_d + 0.8), Vector3(FOYER_HALF_W + 0.4, 1.7, foyer_cz))
	_add_collider(Vector3(FOYER_HALF_W * 2.0 + 1.2, 3.4, 0.8), Vector3(0.0, 1.7, FOYER_Z_MAX + 0.4))


func _build_fireplace_and_trophy(stone_mat: Material, brick_mat: Material, wood_mat: Material, iron_mat: Material, fire_mat: Material, ivory_mat: Material) -> void:
	var fz: float = HALL_Z_MIN + 0.40  # -4.20 (well behind Aldric at -2.55)
	# Raised stone hearth pedestal + brick surround + chimney breast
	_add_box(Vector3(2.80, 0.36, 1.05), Vector3(0.0, 0.18, fz + 0.14), stone_mat)
	_add_box(Vector3(2.45, 1.45, 0.84), Vector3(0.0, 1.08, fz), brick_mat)
	# Dark recessed firebox raised to y=0.45..1.45 so crackling flames glow clearly beside/above Aldric's shoulders
	_add_box(Vector3(1.56, 1.02, 0.28), Vector3(0.0, 0.92, fz + 0.34), _mat_solid(Color(0.08, 0.06, 0.07), 0.95))
	_add_box(Vector3(2.65, 0.18, 1.00), Vector3(0.0, 1.86, fz + 0.06), wood_mat)
	_add_box(Vector3(1.65, 1.55, 0.78), Vector3(0.0, 2.72, fz - 0.04), stone_mat)

	# Firewood logs & raised warm orange flames visible inside firebox
	_add_cylinder(0.11, 0.82, Vector3(-0.22, 0.52, fz + 0.38), wood_mat, Vector3(0.0, 0.0, 84.0))
	_add_cylinder(0.11, 0.82, Vector3(0.22, 0.52, fz + 0.38), wood_mat, Vector3(0.0, 0.0, -82.0))
	var f_xs: Array[float] = [-0.40, -0.15, 0.15, 0.40]
	for i in range(f_xs.size()):
		var fl := _add_cone(0.16, 0.52 if (i == 1 or i == 2) else 0.40, Vector3(f_xs[i], 0.84, fz + 0.40), fire_mat, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_animated_flames.append({"node": fl, "phase": float(i) * 1.4, "scale": 1.0})

	# Stacked firewood logs neatly to the right of fireplace
	for li in range(3):
		_add_cylinder(0.09, 0.65, Vector3(1.56 + float(li) * 0.18, 0.10, fz + 0.20), wood_mat, Vector3(90.0, 0.0, 0.0))
	for li in range(2):
		_add_cylinder(0.09, 0.65, Vector3(1.65 + float(li) * 0.18, 0.25, fz + 0.20), wood_mat, Vector3(90.0, 0.0, 0.0))

	# Pair of Symmetrical Monster Horns Trophy clearly visible at y = 2.45
	var t_pos := Vector3(0.0, 2.45, fz + 0.38)
	_add_box(Vector3(0.76, 0.64, 0.10), t_pos, wood_mat)
	_add_box(Vector3(0.24, 0.22, 0.14), t_pos + Vector3(0.0, -0.04, 0.06), iron_mat)
	var side_dirs: Array[float] = [-1.0, 1.0]
	for sd in side_dirs:
		# Base bone collar + 3 tapered arching horn segments per side
		_add_cylinder(0.085, 0.14, t_pos + Vector3(sd * 0.18, 0.0, 0.08), iron_mat, Vector3(0.0, 0.0, sd * -65.0))
		_add_cylinder(0.075, 0.30, t_pos + Vector3(sd * 0.32, 0.06, 0.12), ivory_mat, Vector3(0.0, 0.0, sd * -55.0))
		_add_cylinder(0.055, 0.28, t_pos + Vector3(sd * 0.50, 0.22, 0.16), ivory_mat, Vector3(0.0, 0.0, sd * -28.0))
		_add_cone(0.042, 0.26, t_pos + Vector3(sd * 0.58, 0.44, 0.18), ivory_mat, GeometryInstance3D.SHADOW_CASTING_SETTING_ON, Vector3(0.0, 0.0, sd * 8.0))

	_add_collider(Vector3(2.65, 1.8, 1.15), Vector3(0.0, 0.9, fz + 0.05))


func _build_mission_board(pos: Vector3, wood_dark: Material, cork_mat: Material, parchment_mat: Material, wax_red: Material, gold_mat: Material) -> void:
	# Mounted flush on BACK wall LEFT of fireplace
	_add_box(Vector3(2.75, 1.48, 0.10), pos, wood_dark)
	_add_box(Vector3(2.48, 1.22, 0.06), pos + Vector3(0.0, 0.0, 0.04), cork_mat)

	# 7 pinned parchment quest sheets with red wax seals & gold tacks (NOT white cubes!)
	var sheets: Array[Vector3] = [
		Vector3(-0.88, 0.24, 0.08),
		Vector3(-0.42, 0.20, 0.09),
		Vector3(0.06, 0.26, 0.08),
		Vector3(0.56, 0.22, 0.09),
		Vector3(0.92, -0.18, 0.08),
		Vector3(-0.62, -0.24, 0.08),
		Vector3(0.14, -0.22, 0.09),
	]
	for i in range(sheets.size()):
		var off := sheets[i]
		var tilt: float = -4.0 if (i % 2 == 0) else 3.5
		_add_box(Vector3(0.36, 0.44, 0.02), pos + off, parchment_mat, Vector3(0.0, 0.0, tilt), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(Vector3(0.05, 0.05, 0.03), pos + off + Vector3(0.0, 0.17, 0.01), gold_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		if i % 2 == 0:
			_add_box(Vector3(0.08, 0.08, 0.03), pos + off + Vector3(0.08, -0.13, 0.01), wax_red, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _build_interior_window(pos: Vector3, sz: Vector2, frame_mat: Material, win_mat: Material, yaw_deg: float) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	add_child(holder)

	var frame := _make_box_node(Vector3(sz.x + 0.18, sz.y + 0.18, 0.10), Vector3.ZERO, frame_mat)
	var glass := _make_box_node(Vector3(sz.x, sz.y, 0.04), Vector3(0.0, 0.0, 0.05), win_mat, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var sill := _make_box_node(Vector3(sz.x + 0.28, 0.10, 0.18), Vector3(0.0, -sz.y * 0.5 - 0.06, 0.05), frame_mat)
	holder.add_child(frame)
	holder.add_child(glass)
	holder.add_child(sill)


func _build_rear_beams_and_chandelier(wood_mat: Material, iron_mat: Material, candle_wax: Material, fire_mat: Material) -> void:
	# Overhead dark oak rafters placed STRICTLY along far back wall (z <= -3.85, y >= 3.3) so characters are NEVER covered
	_add_box(Vector3(14.0, 0.22, 0.24), Vector3(0.0, 3.38, HALL_Z_MIN + 0.35), wood_mat)
	_add_box(Vector3(0.24, 1.0, 0.22), Vector3(-2.6, 3.62, HALL_Z_MIN + 0.35), wood_mat, Vector3(0.0, 0.0, -28.0))
	_add_box(Vector3(0.24, 1.0, 0.22), Vector3(2.6, 3.62, HALL_Z_MIN + 0.35), wood_mat, Vector3(0.0, 0.0, 28.0))

	# High Wrought-Iron Chandelier suspended over rear-right hall area (y = 2.95, x = 2.2, z = -3.1) cleanly visible without covering Aldric/Kuroha
	var ch_pos := Vector3(2.15, 2.95, -3.15)
	_add_cylinder(0.04, 0.55, ch_pos + Vector3(0.0, 0.28, 0.0), iron_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.62
	ring.outer_radius = 0.74
	var ring_mi := MeshInstance3D.new()
	ring_mi.mesh = ring
	ring_mi.material_override = iron_mat
	ring_mi.position = ch_pos
	ring_mi.scale = Vector3(1.0, 0.35, 1.0)
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring_mi)

	for ci in range(6):
		var ang: float = float(ci) * TAU / 6.0
		var cp := ch_pos + Vector3(cos(ang) * 0.68, 0.12, sin(ang) * 0.68)
		_add_cylinder(0.045, 0.16, cp, candle_wax, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		var fl := _add_cone(0.04, 0.11, cp + Vector3(0.0, 0.13, 0.0), fire_mat, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_animated_flames.append({"node": fl, "phase": float(ci) * 0.9, "scale": 1.0})


func _build_reception_counter(wood_dark: Material, wood_warm: Material, gold_mat: Material, parchment_mat: Material, iron_mat: Material, fire_mat: Material) -> void:
	var cz: float = -1.42
	var cw: float = 3.45
	# Carved oak counter body & beveled top (leaves >= 1.1m space for Aldric at z=-2.55 and >= 1.8m side aisles)
	_add_box(Vector3(cw, 0.90, 0.64), Vector3(0.0, 0.45, cz), wood_dark)
	_add_box(Vector3(cw + 0.18, 0.10, 0.78), Vector3(0.0, 0.95, cz), wood_warm)
	_add_box(Vector3(cw - 0.24, 0.07, 0.04), Vector3(0.0, 0.80, cz + 0.34), gold_mat)

	# Open registration ledger book + quill & ink bottle + crafted iron desk lantern
	_add_box(Vector3(0.46, 0.05, 0.32), Vector3(-0.08, 1.02, cz + 0.04), wood_dark)
	_add_box(Vector3(0.20, 0.04, 0.28), Vector3(-0.19, 1.04, cz + 0.04), parchment_mat)
	_add_box(Vector3(0.20, 0.04, 0.28), Vector3(0.03, 1.04, cz + 0.04), parchment_mat)
	_add_cylinder(0.045, 0.09, Vector3(0.32, 1.05, cz + 0.06), iron_mat)

	_add_mini_lantern(Vector3(-1.12, 1.00, cz + 0.08), iron_mat, fire_mat)
	_add_collider(Vector3(cw + 0.12, 1.2, 0.76), Vector3(0.0, 0.6, cz))


func _build_left_gear_wing(wood_dark: Material, wood_warm: Material, leather_mat: Material, green_wool: Material, gold_mat: Material, rug_mat: Material) -> void:
	# Left-wing travel backpacks, supply crates, wooden chest, & Guild Crest plaque
	_build_supply_crate(Vector3(-6.25, 0.0, -3.55), 0.72, wood_warm, wood_dark)
	_build_supply_crate(Vector3(-5.45, 0.0, -3.65), 0.56, wood_warm, wood_dark)
	_build_supply_crate(Vector3(-6.25, 0.72, -3.55), 0.48, wood_warm, wood_dark)

	# Banded oak guild chest
	var ch_pos := Vector3(-6.15, 0.0, 0.45)
	_add_box(Vector3(1.18, 0.64, 0.68), ch_pos + Vector3(0.0, 0.32, 0.0), wood_dark)
	_add_box(Vector3(0.08, 0.68, 0.72), ch_pos + Vector3(-0.42, 0.34, 0.0), gold_mat)
	_add_box(Vector3(0.08, 0.68, 0.72), ch_pos + Vector3(0.42, 0.34, 0.0), gold_mat)
	_add_box(Vector3(0.18, 0.22, 0.05), ch_pos + Vector3(0.0, 0.44, 0.35), gold_mat)
	_add_collider(Vector3(1.22, 0.8, 0.74), ch_pos + Vector3(0.0, 0.4, 0.0))

	# Two Travel Backpacks with Bedrolls resting near chest/crates
	_build_travel_backpack(Vector3(-4.65, 0.0, -3.72), leather_mat, green_wool, gold_mat)
	_build_travel_backpack(Vector3(-5.25, 0.0, 0.58), leather_mat, green_wool, gold_mat)

	# Guild Crossed-Swords Banner Crest mounted on left wall (x = -7.08, z = -0.1)
	_add_box(Vector3(0.06, 1.35, 0.62), Vector3(-HALL_HALF_W + 0.06, 1.78, 0.15), rug_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var crest_tex := _load_tex(CREST_PATH)
	if crest_tex != null:
		var sp := Sprite3D.new()
		sp.texture = crest_tex
		sp.pixel_size = 0.78 / float(maxi(1, crest_tex.get_height()))
		sp.position = Vector3(-HALL_HALF_W + 0.12, 1.92, 0.15)
		sp.rotation_degrees = Vector3(0.0, 90.0, 0.0)
		sp.shaded = false
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		add_child(sp)


func _build_right_tables_wing(wood_warm: Material, wood_dark: Material, iron_mat: Material, gold_mat: Material, fire_mat: Material, _parchment: Material) -> void:
	# Two Adventurer Gathering Tables + Flanking Benches + Wooden Tankards & Craft Lanterns
	var table_spots: Array[Vector3] = [
		Vector3(4.65, 0.0, -2.15),
		Vector3(4.65, 0.0, 0.15),
	]
	for tpos in table_spots:
		_add_box(Vector3(2.35, 0.10, 1.05), tpos + Vector3(0.0, 0.68, 0.0), wood_warm)
		var legs: Array[Vector2] = [Vector2(-0.96, -0.38), Vector2(0.96, -0.38), Vector2(-0.96, 0.38), Vector2(0.96, 0.38)]
		for lo in legs:
			_add_box(Vector3(0.12, 0.64, 0.12), tpos + Vector3(lo.x, 0.32, lo.y), wood_dark)

		# North & South flanking wooden benches
		_add_box(Vector3(2.05, 0.08, 0.34), tpos + Vector3(0.0, 0.38, -0.78), wood_dark)
		_add_box(Vector3(2.05, 0.08, 0.34), tpos + Vector3(0.0, 0.38, 0.78), wood_dark)
		_add_box(Vector3(0.10, 0.36, 0.28), tpos + Vector3(-0.78, 0.18, -0.78), wood_dark)
		_add_box(Vector3(0.10, 0.36, 0.28), tpos + Vector3(0.78, 0.18, -0.78), wood_dark)
		_add_box(Vector3(0.10, 0.36, 0.28), tpos + Vector3(-0.78, 0.18, 0.78), wood_dark)
		_add_box(Vector3(0.10, 0.36, 0.28), tpos + Vector3(0.78, 0.18, 0.78), wood_dark)

		# Wooden tankards (mugs) + small iron lantern on table
		_build_tankard(tpos + Vector3(-0.62, 0.73, 0.16), wood_warm, iron_mat)
		_build_tankard(tpos + Vector3(0.55, 0.73, -0.14), wood_warm, iron_mat)
		_build_tankard(tpos + Vector3(0.78, 0.73, 0.22), wood_warm, gold_mat)
		_add_mini_lantern(tpos + Vector3(0.0, 0.73, 0.0), iron_mat, fire_mat)

		_add_collider(Vector3(2.40, 1.0, 1.90), tpos + Vector3(0.0, 0.5, 0.0))


func _build_supply_crate(pos: Vector3, sz: float, wood_warm: Material, wood_dark: Material) -> void:
	_add_box(Vector3(sz, sz, sz), pos + Vector3(0.0, sz * 0.5, 0.0), wood_warm)
	_add_box(Vector3(sz + 0.04, 0.08, sz + 0.04), pos + Vector3(0.0, sz - 0.05, 0.0), wood_dark)
	_add_box(Vector3(sz + 0.04, 0.08, sz + 0.04), pos + Vector3(0.0, 0.05, 0.0), wood_dark)
	_add_collider(Vector3(sz, sz, sz), pos + Vector3(0.0, sz * 0.5, 0.0))


func _build_travel_backpack(pos: Vector3, leather_mat: Material, bedroll_mat: Material, gold_mat: Material) -> void:
	_add_box(Vector3(0.42, 0.48, 0.28), pos + Vector3(0.0, 0.24, 0.0), leather_mat)
	_add_box(Vector3(0.36, 0.16, 0.30), pos + Vector3(0.0, 0.38, 0.02), leather_mat)
	_add_box(Vector3(0.08, 0.10, 0.04), pos + Vector3(0.0, 0.30, 0.17), gold_mat)
	_add_cylinder(0.10, 0.46, pos + Vector3(0.0, 0.54, -0.02), bedroll_mat, Vector3(0.0, 0.0, 90.0))


func _build_tankard(pos: Vector3, wood_mat: Material, band_mat: Material) -> void:
	_add_cylinder(0.075, 0.18, pos + Vector3(0.0, 0.09, 0.0), wood_mat)
	_add_cylinder(0.082, 0.03, pos + Vector3(0.0, 0.04, 0.0), band_mat)
	_add_cylinder(0.082, 0.03, pos + Vector3(0.0, 0.15, 0.0), band_mat)


func _add_mini_lantern(pos: Vector3, iron_mat: Material, glass_mat: Material) -> void:
	_add_box(Vector3(0.20, 0.04, 0.20), pos + Vector3(0.0, 0.02, 0.0), iron_mat)
	var core := _add_cylinder(0.06, 0.15, pos + Vector3(0.0, 0.11, 0.0), glass_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_animated_flames.append({"node": core, "phase": pos.x * 1.3 + pos.z, "scale": 1.0})
	_add_box(Vector3(0.22, 0.05, 0.22), pos + Vector3(0.0, 0.21, 0.0), iron_mat)
	_add_box(Vector3(0.12, 0.06, 0.12), pos + Vector3(0.0, 0.26, 0.0), iron_mat)


func _add_room_omni(pos: Vector3, col: Color, energy: float, light_range: float) -> void:
	if _omni_count >= 3:
		return
	var light := BuildingStandards.configure_shadowless_omni(pos, col, energy, light_range, 1.25)
	add_child(light)
	_omni_count += 1


func _spawn_dust_sparks() -> void:
	var spark_mat := _mat_solid(Color(1.0, 0.86, 0.48, 0.90), 0.2, 0.0, 1.2, Color(1.0, 0.78, 0.36))
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var q := QuadMesh.new()
	q.size = Vector2(0.055, 0.055)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6401
	for _i in range(14):
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = spark_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bp := Vector3(rng.randf_range(-5.8, 5.8), rng.randf_range(0.75, 2.45), rng.randf_range(-3.6, 2.2))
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


func _add_cone(radius: float, height: float, pos: Vector3, mat: Material, cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.005
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 10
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
