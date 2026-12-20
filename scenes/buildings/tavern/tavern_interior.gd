extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"

# The Moonlit Tankard (tavern) Tahap 12A — Non-Rectangular 5-Zone Coaching Inn Interior Shell ONLY
# NO loose props yet and NO custom Bram sprite yet (reserved for Tahap 12B).
# Architectural 5-zone structure (ZERO plain empty rectangle!):
#   Z1 (NW): L-shaped dark oak bar counter + taproom stone floor + recessed back-bar keg header (Bram behind bar!)
#   Z2 (SW): 2 recessed dining booths carved by 3 structural plaster/teal/oak wing walls
#   Z3 (N-Center): Raised oak bard stage (+0.22m) + massive stone & oak-bressummer Inglenook Fireplace
#   Z4 (EAST SIDE — NOT rear wall like library!): Decorative 2nd-floor inn gallery w/ 2 arched Guest Room Doors
#      & blocked decorative staircase along East-South wall (BuildingStandards.add_nonwalkable_stair_blocker)
#   Z5 (Center-South): Central dining zone + low entry draft screen framing open exit vestibule
# Strictly 3 shadowless OmniLight3Ds, walkways >= 1.60 m, NO debug floor markers.

const ROOM_W := 11.20
const ROOM_D := 8.20
const HALF_W := ROOM_W * 0.5   # 5.60
const HALF_D := ROOM_D * 0.5   # 4.10
const WALL_H := 3.25
const WAINSCOT_H := 1.02
const GALLERY_Y := 2.02

@onready var walk_bounds: Node = $WalkBounds
@onready var camera_config: Node = $CameraConfig

var _tex_cache: Dictionary = {}
var _sparks: Array[Dictionary] = []
var _beam_tex: ImageTexture = null
var _glow_tex: ImageTexture = null


func _ready() -> void:
	walk_bounds.set_meta(&"min_xz", Vector2(-5.05, -2.55))
	walk_bounds.set_meta(&"max_xz", Vector2(5.05, 3.62))

	camera_config.set_meta(&"min_cam", Vector2(-0.35, -0.35))
	camera_config.set_meta(&"max_cam", Vector2(0.35, 0.35))
	camera_config.set_meta(&"camera_offset", Vector3(0.0, 16.8, 36.2))
	camera_config.set_meta(&"look_offset", Vector3(0.0, 2.08, -0.52))

	_build_interior()


func _process(delta: float) -> void:
	for s in _sparks:
		var node := s["node"] as MeshInstance3D
		var t: float = float(s["t"]) + delta * float(s["spd"])
		if t > 1.0:
			t -= 1.0
		s["t"] = t
		var bx: float = float(s["bx"])
		var bz: float = float(s["bz"])
		var sway: float = sin(t * TAU + float(s["phase"])) * float(s["amp"])
		node.position = Vector3(bx + sway, 0.58 + t * 1.35, bz)
		var sc: float = lerpf(1.0, 0.35, t)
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


func _mat_surf(
	fname: String,
	surf_w: float,
	surf_h: float,
	tint: Color = Color.WHITE,
	roughness: float = 0.94,
	explicit_uv: Vector2 = Vector2.ZERO
) -> StandardMaterial3D:
	var tex := _load_tex(TEX_DIR + fname)
	var uvs: Vector2 = explicit_uv if explicit_uv != Vector2.ZERO else BuildingStandards.uv_scale_for_surface(surf_w, surf_h, 64.0)
	var m := BuildingStandards.make_nearest_material(tex, null, tint, uvs, roughness, false, Color.BLACK, 0.0)
	m.metallic_specular = 0.0
	m.emission_enabled = false
	return m


func _mat_solid(col: Color, roughness: float = 0.88, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	m.metallic = metallic
	m.metallic_specular = 0.0 if metallic == 0.0 else 0.44
	return m


func _build_interior() -> void:
	# Doubled BoxMesh UV density -> crisp ~0.50 m stone cobble & warm oak plank scale!
	var floor_oak := _mat_surf("floor_tavern_oak_planks.png", ROOM_W, ROOM_D, Color(0.88, 0.84, 0.78, 1.0), 0.94, Vector2(ROOM_W * 0.85, ROOM_D * 0.85))
	var floor_stone := _mat_surf("stone_tavern_hearth_cobble.png", 4.6, 2.5, Color(0.76, 0.73, 0.68, 1.0), 0.96, Vector2(4.6, 2.5))
	var floor_under := _mat_surf("stone_tavern_hearth_cobble.png", 2.0, 2.0, Color(0.36, 0.33, 0.30, 1.0), 0.98)

	var plaster_n := _mat_surf("plaster_tavern_warm_muted.png", ROOM_W, WALL_H - WAINSCOT_H, Color(0.76, 0.72, 0.66, 1.0), 0.96, Vector2(ROOM_W * 0.75, (WALL_H - WAINSCOT_H) * 0.75))
	var plaster_s := _mat_surf("plaster_tavern_warm_muted.png", ROOM_D, WALL_H - WAINSCOT_H, Color(0.80, 0.76, 0.70, 1.0), 0.96, Vector2(ROOM_D * 0.75, (WALL_H - WAINSCOT_H) * 0.75))
	var plaster_div := _mat_surf("plaster_tavern_warm_muted.png", 1.8, 0.9, Color(0.78, 0.74, 0.68, 1.0), 0.96, Vector2(1.8, 0.9))

	var wood_dark := _mat_surf("wood_tavern_oak_dark.png", 2.0, 1.4, Color(0.94, 0.88, 0.82, 1.0), 0.92)
	var wood_bar_top := _mat_surf("floor_tavern_oak_planks.png", 3.6, 0.8, Color(1.06, 0.96, 0.86, 1.0), 0.84, Vector2(3.2, 0.7))
	var wood_stage := _mat_surf("floor_tavern_oak_planks.png", 2.8, 2.4, Color(0.96, 0.88, 0.78, 1.0), 0.90, Vector2(2.8, 2.4))
	var wood_door := _mat_surf("door_tavern_moon_oak.png", 1.0, 1.5, Color(0.90, 0.84, 0.78, 1.0), 0.86, Vector2(3.0, 2.0))
	var stone_hearth := _mat_surf("stone_tavern_hearth_cobble.png", 2.2, 2.4, Color(0.84, 0.80, 0.74, 1.0), 0.95, Vector2(2.4, 2.4))

	var teal_panel := _mat_solid(Color(0.15, 0.25, 0.24, 1.0), 0.92, 0.0)
	var brass_moon := _mat_solid(Color(0.82, 0.68, 0.32, 1.0), 0.40, 0.56)
	var iron_mat := _mat_solid(Color(0.16, 0.15, 0.15, 1.0), 0.48, 0.65)
	var firebox_dark := _mat_solid(Color(0.08, 0.07, 0.07, 1.0), 0.98, 0.0)
	var ember_mat := _mat_solid(Color(0.92, 0.44, 0.12, 1.0), 0.82, 0.0)
	ember_mat.emission_enabled = true
	ember_mat.emission = Color(0.96, 0.50, 0.14, 1.0)
	ember_mat.emission_energy_multiplier = 1.05

	var win_moon := _mat_solid(Color(0.84, 0.72, 0.40, 1.0), 0.36, 0.0)
	win_moon.emission_enabled = true
	win_moon.emission = Color(0.88, 0.74, 0.34, 1.0)
	win_moon.emission_energy_multiplier = 0.32

	# ---------------------------------------------------------
	# 1. FLOOR (WARM OAK PLANKS + TAPROOM STONE INSET + EXIT THRESHOLD — ZERO DEBUG BOXES!)
	# ---------------------------------------------------------
	_add_box(Vector3(ROOM_W + 0.48, 0.32, ROOM_D + 0.48), Vector3(0.0, -0.26, 0.0), floor_under)
	_add_box(Vector3(ROOM_W, 0.16, ROOM_D), Vector3(0.0, -0.08, 0.0), floor_oak, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Taproom stone cobble floor behind/under L-bar (NW corner, breaks floor monotony!)
	_add_box(Vector3(4.65, 0.018, 2.55), Vector3(-3.25, 0.009, -2.80), floor_stone, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Exit wide oak threshold plank (2.10 x 0.64 m)
	_add_box(Vector3(2.10, 0.024, 0.64), Vector3(0.0, 0.012, HALF_D - 0.32), wood_bar_top, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(2.14, 0.028, 0.05), Vector3(0.0, 0.014, HALF_D - 0.64), iron_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# ---------------------------------------------------------
	# 2. OUTER WALLS (DARK OAK WAINSCOT + DIMMED WARM PLASTER + HALF-TIMBER POSTS)
	# Softened shadows on West wall geometry so no hard diagonal black bars cut left floor!
	# ---------------------------------------------------------
	var upper_h: float = WALL_H - WAINSCOT_H
	var upper_y: float = WAINSCOT_H + upper_h * 0.5
	# North wall
	_add_box(Vector3(ROOM_W, WAINSCOT_H, 0.24), Vector3(0.0, WAINSCOT_H * 0.5, -HALF_D - 0.10), wood_dark)
	_add_box(Vector3(ROOM_W, upper_h, 0.24), Vector3(0.0, upper_y, -HALF_D - 0.10), plaster_n)
	_add_box(Vector3(ROOM_W + 0.14, 0.09, 0.28), Vector3(0.0, WAINSCOT_H, -HALF_D - 0.08), teal_panel)
	_add_box(Vector3(ROOM_W + 0.30, 0.18, 0.32), Vector3(0.0, WALL_H + 0.05, -HALF_D - 0.06), wood_dark)
	# West & East side walls (shadows OFF on side faces!)
	for sx in [-1.0, 1.0]:
		var wx: float = sx * (HALF_W + 0.10)
		_add_box(Vector3(0.24, WAINSCOT_H, ROOM_D), Vector3(wx, WAINSCOT_H * 0.5, 0.0), wood_dark, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(Vector3(0.24, upper_h, ROOM_D), Vector3(wx, upper_y, 0.0), plaster_s, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(Vector3(0.28, 0.09, ROOM_D + 0.10), Vector3(sx * (HALF_W + 0.08), WAINSCOT_H, 0.0), teal_panel, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(Vector3(0.32, 0.18, ROOM_D + 0.18), Vector3(sx * (HALF_W + 0.06), WALL_H + 0.05, 0.0), wood_dark, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# South low cutaway wall (0.46 m) leaving 2.10 m open exit
	var side_seg_w: float = HALF_W - 1.05
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(side_seg_w, 0.46, 0.24), Vector3(sx * (1.05 + side_seg_w * 0.5), 0.23, HALF_D + 0.10), stone_hearth)
		_add_box(Vector3(side_seg_w, 0.08, 0.28), Vector3(sx * (1.05 + side_seg_w * 0.5), 0.48, HALF_D + 0.09), wood_dark)

	# Half-timber wall pilasters & diagonal braces on North/West walls (West shadow OFF!)
	for px in [-5.48, -3.20, -0.55, 2.75, 5.48]:
		var sh_m := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if px < 0.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_add_box(Vector3(0.20, WALL_H, 0.20), Vector3(px, WALL_H * 0.5, -HALF_D + 0.06), wood_dark, Vector3.ZERO, sh_m)
	for pz in [-3.95, -0.85, 2.05, 3.95]:
		_add_box(Vector3(0.20, WALL_H, 0.20), Vector3(-HALF_W + 0.06, WALL_H * 0.5, pz), wood_dark, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# West mullioned windows w/ muted teal trim + soft additive wall-wash so booths & left wall read clearly!
	for wz in [-2.30, 1.25, 2.85]:
		_add_tavern_window(Vector3(-HALF_W + 0.02, 1.88, wz), 90.0, wood_dark, teal_panel, win_moon)
		_add_soft_beam(Vector3(-HALF_W + 1.15, 1.48, wz), Vector2(1.22, 2.15), Vector3(0.0, 90.0, 34.0), Color(0.94, 0.84, 0.58, 0.13))
	_add_soft_glow_quad(Vector3(-HALF_W + 0.24, 1.72, 1.45), Vector2(4.60, 2.40), Color(0.96, 0.88, 0.72, 0.12), Vector3(0.0, 90.0, 0.0))

	# ---------------------------------------------------------
	# 3. ZONA 1 — L-SHAPED DARK OAK BAR COUNTER & BACK-BAR HEADER (NW)
	# ---------------------------------------------------------
	_build_l_bar_zone(wood_dark, wood_bar_top, teal_panel, brass_moon, iron_mat)

	# ---------------------------------------------------------
	# 4. ZONA 2 — RECESSED WEST DINING BOOTHS (3 STRUCTURAL WING WALLS)
	# ---------------------------------------------------------
	_build_west_booths_zone(wood_dark, plaster_div, teal_panel, brass_moon)

	# ---------------------------------------------------------
	# 5. ZONA 3 — RAISED OAK BARD STAGE & STONE INGLENOOK FIREPLACE (N-CENTER)
	# ---------------------------------------------------------
	_build_stage_and_hearth_zone(wood_stage, wood_dark, stone_hearth, brass_moon, iron_mat, firebox_dark, ember_mat)

	# ---------------------------------------------------------
	# 6. ZONA 4 — EAST-SIDE DECORATIVE 2ND FLOOR INN GALLERY & BLOCKED STAIRS
	# (Strictly along EAST WALL — completely different from library rear mezzanine!)
	# ---------------------------------------------------------
	_build_east_gallery_and_stairs(wood_dark, wood_bar_top, plaster_div, teal_panel, wood_door, brass_moon, win_moon)

	# ---------------------------------------------------------
	# 7. ZONA 5 — ENTRY VESTIBULE DRAFT SCREEN (BREAKS OPEN RECTANGLE!)
	# ---------------------------------------------------------
	_build_entry_draft_screen(wood_dark, plaster_div, teal_panel, brass_moon)

	# ---------------------------------------------------------
	# 8. STRICT 3 SHADOWLESS OMNILIGHT3Ds (L1 hearth/stage, L2 dining/bar, L3 west booths/wall)
	# ---------------------------------------------------------
	add_child(BuildingStandards.configure_shadowless_omni(
		Vector3(1.00, 1.65, -2.35),
		Color(1.0, 0.68, 0.34, 1.0),
		1.38,
		7.8,
		1.15
	))
	add_child(BuildingStandards.configure_shadowless_omni(
		Vector3(-0.45, 2.55, 0.45),
		Color(0.98, 0.88, 0.68, 1.0),
		1.08,
		9.6,
		1.10
	))
	add_child(BuildingStandards.configure_shadowless_omni(
		Vector3(-3.25, 2.35, 1.25),
		Color(0.94, 0.86, 0.72, 1.0),
		1.06,
		8.8,
		1.12
	))


func _build_l_bar_zone(wood_dark: Material, wood_bar_top: Material, teal_panel: Material, brass_moon: Material, iron_mat: Material) -> void:
	# Main east-west bar front (x = -4.70..-0.98, z = -1.58, len = 3.72 m)
	_add_box(Vector3(3.72, 0.96, 0.46), Vector3(-2.84, 0.48, -1.58), wood_dark)
	_add_box(Vector3(3.56, 0.66, 0.06), Vector3(-2.84, 0.50, -1.34), teal_panel)
	# Carved dark-oak vertical paneling stiles across bar front (breaks flat color strip!)
	for sx in [-4.58, -3.72, -2.84, -1.96, -1.10]:
		_add_box(Vector3(0.10, 0.72, 0.09), Vector3(sx, 0.50, -1.33), wood_dark)
	_add_box(Vector3(3.86, 0.09, 0.60), Vector3(-2.84, 1.00, -1.58), wood_bar_top)
	# Brass tavern footrail along front base
	_add_box(Vector3(3.66, 0.04, 0.04), Vector3(-2.84, 0.14, -1.26), brass_moon)
	_add_collider(Vector3(3.84, 1.15, 0.58), Vector3(-2.84, 0.575, -1.58))

	# North-south return bar leg forming true L-shape (x = -1.20, z = -3.25..-1.58, len = 1.67 m)
	_add_box(Vector3(0.46, 0.96, 1.68), Vector3(-1.20, 0.48, -2.42), wood_dark)
	_add_box(Vector3(0.06, 0.66, 1.50), Vector3(-0.96, 0.50, -2.42), teal_panel)
	_add_box(Vector3(0.58, 0.09, 1.78), Vector3(-1.20, 1.00, -2.42), wood_bar_top)
	_add_collider(Vector3(0.58, 1.15, 1.76), Vector3(-1.20, 0.575, -2.42))

	# Back-bar architectural alcove header & shelf ledges on NW wall (slot for 12B kegs & bottles!)
	_add_box(Vector3(3.60, 0.14, 0.42), Vector3(-3.25, 2.52, -3.84), wood_dark)
	_add_box(Vector3(3.40, 0.08, 0.34), Vector3(-3.25, 1.56, -3.88), wood_bar_top)
	for sx in [-4.95, -1.55]:
		_add_box(Vector3(0.18, 2.52, 0.38), Vector3(sx, 1.26, -3.84), wood_dark)
	# Iron hanging pot/mug rail under bar header
	_add_box(Vector3(3.25, 0.04, 0.04), Vector3(-3.25, 2.38, -3.72), iron_mat)


func _build_west_booths_zone(wood_dark: Material, plaster_div: Material, teal_panel: Material, brass_moon: Material) -> void:
	# 3 structural timber-and-plaster booth divider wing walls (x = -5.60..-3.80, h = 1.38 m)
	# Carves 2 intimate recessed booths along the West wall (z = 0.45..2.05 and z = 2.05..3.65)
	for bz in [0.45, 2.05, 3.65]:
		_add_box(Vector3(1.80, 0.72, 0.24), Vector3(-4.70, 0.36, bz), teal_panel, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(Vector3(1.78, 0.58, 0.22), Vector3(-4.70, 1.01, bz), plaster_div, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(Vector3(1.86, 0.09, 0.28), Vector3(-4.70, 1.34, bz), wood_dark, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		# Heavy oak terminal post + brass cap finial on inner end of each divider
		_add_box(Vector3(0.18, 1.48, 0.28), Vector3(-3.82, 0.74, bz), wood_dark, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(Vector3(0.12, 0.08, 0.12), Vector3(-3.82, 1.52, bz), brass_moon, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_collider(Vector3(1.86, 1.48, 0.30), Vector3(-4.70, 0.74, bz))


func _build_stage_and_hearth_zone(
	wood_stage: Material,
	wood_dark: Material,
	stone_hearth: Material,
	brass_moon: Material,
	iron_mat: Material,
	firebox_dark: Material,
	ember_mat: Material
) -> void:
	# Raised oak Bard Stage (x = -0.20..+2.65, z = -4.00..-1.55, h = 0.22 m)
	_add_box(Vector3(2.85, 0.22, 2.45), Vector3(1.225, 0.11, -2.775), wood_stage, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Dark oak & moon-brass stage step rim
	_add_box(Vector3(2.90, 0.06, 0.08), Vector3(1.225, 0.21, -1.53), brass_moon, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.08, 0.06, 2.48), Vector3(-0.21, 0.21, -2.775), brass_moon, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.18, 2.95, 0.18), Vector3(2.58, 1.58, -1.62), wood_dark)

	# Massive Stone & Oak-Bressummer Inglenook Fireplace (x = +1.00, z = -3.62)
	var hp := Vector3(1.00, 0.22, -3.62)
	_add_box(Vector3(1.96, 0.12, 0.92), hp + Vector3(0.0, 0.06, 0.12), stone_hearth)
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(0.46, 1.38, 0.72), hp + Vector3(sx * 0.72, 0.75, 0.02), stone_hearth)
	_add_box(Vector3(1.12, 1.24, 0.24), hp + Vector3(0.0, 0.70, -0.20), firebox_dark)
	# Heavy carved dark-oak bressummer mantelpiece beam
	_add_box(Vector3(2.14, 0.20, 0.86), hp + Vector3(0.0, 1.48, 0.06), wood_dark)
	_add_box(Vector3(2.16, 0.05, 0.05), hp + Vector3(0.0, 1.48, 0.50), brass_moon)
	# Tapered stone chimney breast reaching ceiling
	_add_box(Vector3(1.80, 0.74, 0.74), hp + Vector3(0.0, 1.94, 0.0), stone_hearth)
	_add_box(Vector3(1.36, 0.78, 0.62), hp + Vector3(0.0, 2.66, -0.06), stone_hearth)
	_add_box(Vector3(1.86, 0.07, 0.78), hp + Vector3(0.0, 1.62, 0.0), iron_mat)

	# Active LayeredOrganicFlame + glowing hearth logs + soft additive glow + 6 rising ember sparks
	_add_box(Vector3(0.92, 0.12, 0.36), hp + Vector3(0.0, 0.18, 0.04), ember_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var flame := LayeredOrganicFlame.new()
	flame.configure(0.76, 0.74, 0.30, false, null, 0.0)
	flame.position = hp + Vector3(0.0, 0.24, 0.04)
	add_child(flame)
	_add_soft_glow_quad(hp + Vector3(0.0, 0.76, 0.44), Vector2(1.95, 1.35), Color(0.98, 0.56, 0.18, 0.18))

	var spark_mat := StandardMaterial3D.new()
	spark_mat.albedo_color = Color(1.0, 0.74, 0.30, 0.90)
	spark_mat.emission_enabled = true
	spark_mat.emission = Color(1.0, 0.64, 0.20, 1.0)
	spark_mat.emission_energy_multiplier = 1.35
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	for i in range(6):
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.05, 0.05)
		mi.mesh = q
		mi.material_override = spark_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bx: float = hp.x + lerpf(-0.38, 0.38, float(i) / 5.0)
		var bz: float = hp.z + 0.06 + sin(float(i) * 1.9) * 0.08
		mi.position = Vector3(bx, 0.58, bz)
		add_child(mi)
		_sparks.append({
			"node": mi,
			"bx": bx,
			"bz": bz,
			"t": fmod(float(i) * 0.19, 1.0),
			"spd": 0.36 + float(i % 3) * 0.11,
			"phase": float(i) * 1.3,
			"amp": 0.07 + float(i % 2) * 0.04,
		})

	_add_collider(Vector3(2.02, 2.4, 1.08), Vector3(1.00, 1.2, -3.52))


func _build_east_gallery_and_stairs(
	wood_dark: Material,
	wood_tread: Material,
	_plaster_div: Material,
	teal_panel: Material,
	wood_door: Material,
	brass_moon: Material,
	win_moon: Material
) -> void:
	# Decorative 2nd-floor inn gallery strictly along the EAST SIDE (x = +3.75..+5.60, z = -4.00..+0.25)
	# Ends cleanly at z = +0.25 so the 10-step staircase meets the landing with ZERO overlap!
	var gal_w: float = 1.85
	var gal_cx: float = HALF_W - gal_w * 0.5  # +4.675
	_add_box(Vector3(gal_w, 0.16, 4.25), Vector3(gal_cx, GALLERY_Y - 0.08, -1.875), wood_dark)
	_add_box(Vector3(0.18, 0.18, 4.30), Vector3(3.80, GALLERY_Y - 0.08, -1.875), wood_tread)
	# Supporting dark oak timber posts beneath gallery front edge (leaving north under-gallery nook open!)
	for pz in [-3.75, -1.75, 0.22]:
		_add_box(Vector3(0.20, GALLERY_Y - 0.16, 0.20), Vector3(3.84, (GALLERY_Y - 0.16) * 0.5, pz), wood_dark)
		_add_box(Vector3(0.10, 0.44, 0.10), Vector3(3.84, GALLERY_Y - 0.32, pz + 0.18), wood_dark, Vector3(-42.0, 0.0, 0.0))

	# Gallery timber balustrade railing along x = +3.82 (z = -3.95..+0.22)
	_add_box(Vector3(0.12, 0.08, 4.24), Vector3(3.82, GALLERY_Y + 0.60, -1.86), wood_tread)
	for bi in range(13):
		var bz: float = lerpf(-3.90, 0.22, float(bi) / 12.0)
		var is_newel: bool = (bi == 0 or bi == 6 or bi == 12)
		_add_box(
			Vector3(0.13 if is_newel else 0.06, 0.64 if is_newel else 0.52, 0.13 if is_newel else 0.06),
			Vector3(3.82, GALLERY_Y + 0.31, bz),
			wood_dark
		)

	# 2 Decorative Inn Guest Room Doors set into upper East wall (facing west into tavern hall!)
	for idx in range(2):
		var dz: float = -2.45 if idx == 0 else -0.85
		var dpos := Vector3(HALF_W - 0.04, GALLERY_Y + 0.62, dz)
		_add_box(Vector3(0.10, 1.24, 0.92), dpos, wood_dark)
		_add_box(Vector3(0.08, 1.12, 0.76), dpos + Vector3(-0.03, -0.02, 0.0), wood_door)
		_add_box(Vector3(0.10, 0.10, 0.98), dpos + Vector3(-0.02, 0.64, 0.0), teal_panel)
		# Warm brass room number plaque + soft door transom glint
		_add_box(Vector3(0.06, 0.12, 0.22), dpos + Vector3(-0.06, 0.42, 0.0), brass_moon)
		_add_box(Vector3(0.04, 0.08, 0.52), dpos + Vector3(-0.05, 0.56, 0.0), win_moon, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Decorative 10-step Timber Staircase rising South -> North along East wall (z = +2.85 -> +0.28)
	var step_n: int = 10
	for si in range(step_n):
		var t: float = float(si + 1) / float(step_n)
		var sz: float = lerpf(2.85, 0.36, t)
		var sy: float = GALLERY_Y * t
		_add_box(Vector3(1.28, sy, 0.26), Vector3(4.76, sy * 0.5, sz), wood_dark)
		_add_box(Vector3(1.34, 0.055, 0.30), Vector3(4.76, sy - 0.02, sz + 0.01), wood_tread)
		_add_box(Vector3(0.055, 0.64, 0.055), Vector3(4.12, sy + 0.32, sz), wood_dark)

	# Stair bottom newel post & flush angled handrail climbing South (+2.94, 0.88) -> North (+0.22, GALLERY_Y+0.60)
	_add_box(Vector3(0.15, 0.96, 0.15), Vector3(4.12, 0.48, 2.94), wood_dark)
	_add_box(Vector3(0.12, 0.12, 0.12), Vector3(4.12, 1.00, 2.94), brass_moon)
	var r_dz: float = 2.94 - 0.22
	var r_dy: float = (GALLERY_Y + 0.60) - 0.88
	var r_len: float = sqrt(r_dz * r_dz + r_dy * r_dy) + 0.12
	var r_ang: float = rad_to_deg(atan2(r_dy, r_dz))
	_add_box(
		Vector3(0.10, 0.085, r_len),
		Vector3(4.12, (0.88 + GALLERY_Y + 0.60) * 0.5, (2.94 + 0.22) * 0.5),
		wood_tread,
		Vector3(r_ang, 0.0, 0.0)
	)

	# Mandatory nonwalkable stair blocker (player cannot climb decorative East gallery stairs!)
	BuildingStandards.add_nonwalkable_stair_blocker(self, Vector3(4.76, 1.00, 1.60), Vector3(1.52, 2.00, 2.86))


func _build_entry_draft_screen(wood_dark: Material, plaster_div: Material, teal_panel: Material, brass_moon: Material) -> void:
	# Low structural oak-and-plaster draft screen flanking south entrance vestibule (x = +1.45..+3.05, z = +2.68)
	_add_box(Vector3(1.60, 0.62, 0.24), Vector3(2.25, 0.31, 2.68), teal_panel)
	_add_box(Vector3(1.56, 0.48, 0.22), Vector3(2.25, 0.86, 2.68), plaster_div)
	_add_box(Vector3(1.68, 0.09, 0.28), Vector3(2.25, 1.14, 2.68), wood_dark)
	for px in [1.46, 3.04]:
		_add_box(Vector3(0.18, 1.24, 0.28), Vector3(px, 0.62, 2.68), wood_dark)
		_add_box(Vector3(0.10, 0.08, 0.10), Vector3(px, 1.28, 2.68), brass_moon)
	_add_collider(Vector3(1.68, 1.28, 0.32), Vector3(2.25, 0.64, 2.68))


func _add_tavern_window(pos: Vector3, yaw_deg: float, wood_mat: Material, teal_mat: Material, glass_mat: Material) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	add_child(holder)
	_add_box_to(holder, Vector3(0.96, 0.86, 0.08), Vector3(0.0, 0.0, 0.02), teal_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box_to(holder, Vector3(0.76, 0.68, 0.04), Vector3(0.0, 0.0, 0.05), glass_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box_to(holder, Vector3(0.05, 0.70, 0.06), Vector3(0.0, 0.0, 0.07), wood_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box_to(holder, Vector3(0.78, 0.05, 0.06), Vector3(0.0, 0.0, 0.07), wood_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _get_beam_tex() -> ImageTexture:
	if _beam_tex != null:
		return _beam_tex
	var w: int = 32
	var h: int = 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var v: float = float(y) / float(h - 1)
		var y_fade: float = pow(1.0 - v, 1.35) * smoothstep(0.0, 0.14, v)
		for x in range(w):
			var u: float = (float(x) / float(w - 1)) * 2.0 - 1.0
			var x_fade: float = maxf(0.0, cos(u * PI * 0.5))
			x_fade = x_fade * x_fade
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(x_fade * y_fade, 0.0, 1.0)))
	_beam_tex = ImageTexture.create_from_image(img)
	return _beam_tex


func _get_glow_tex() -> ImageTexture:
	if _glow_tex != null:
		return _glow_tex
	var sz: int = 32
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		var dy: float = (float(y) / float(sz - 1)) * 2.0 - 1.0
		for x in range(sz):
			var dx: float = (float(x) / float(sz - 1)) * 2.0 - 1.0
			var d: float = clampf(sqrt(dx * dx + dy * dy), 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, pow(1.0 - d, 2.2)))
	_glow_tex = ImageTexture.create_from_image(img)
	return _glow_tex


func _add_soft_beam(pos: Vector3, sz: Vector2, rot_deg: Vector3, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = sz
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.albedo_texture = _get_beam_tex()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _add_soft_glow_quad(pos: Vector3, sz: Vector2, col: Color, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = sz
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.albedo_texture = _get_glow_tex()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _add_collider(size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = pos
	body.add_child(cs)
	add_child(body)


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
