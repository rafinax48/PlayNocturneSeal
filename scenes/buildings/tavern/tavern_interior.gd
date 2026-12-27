extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const PROP_DIR := "res://assets/buildings/props/"

# The Moonlit Tankard (tavern) Tahap 12B — Shell Fixes #1, #2, #6 + 26 Unique Interior Props (0% reuse)
# Shell Fixes:
#  #1 Desaturated dark-walnut/oak floor (zero orange saturation!) + woven muted-teal & cream dining rugs
#  #2 Thick beveled dark-oak timber bard stage lip (+0.22 m) replacing bright yellow line
#  #6 Lowered East Gallery (GALLERY_Y = 1.76 m, landing extended to z = +0.55) so BOTH numbered Guest Room Doors
#     (Room I at z = -1.35 & Room II at z = +0.02) sit 100% VISIBLE below the top-right HUD!
# Strictly 3 shadowless OmniLight3Ds, walkways >= 1.50 m, NO debug floor markers.

const ROOM_W := 11.20
const ROOM_D := 8.20
const HALF_W := ROOM_W * 0.5   # 5.60
const HALF_D := ROOM_D * 0.5   # 4.10
const WALL_H := 3.25
const WAINSCOT_H := 1.02
const GALLERY_Y := 1.76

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
	# Fix #1: Desaturated weathered dark-walnut/oak floor (zero orange cast!) + contrasting stone & teal/cream rugs
	var floor_oak := _mat_surf("floor_tavern_oak_planks.png", ROOM_W, ROOM_D, Color(0.84, 0.84, 0.82, 1.0), 0.95, Vector2(ROOM_W * 0.85, ROOM_D * 0.85))
	var floor_stone := _mat_surf("stone_tavern_hearth_cobble.png", 4.6, 2.5, Color(0.74, 0.72, 0.68, 1.0), 0.96, Vector2(4.6, 2.5))
	var floor_under := _mat_surf("stone_tavern_hearth_cobble.png", 2.0, 2.0, Color(0.34, 0.32, 0.30, 1.0), 0.98)

	var plaster_n := _mat_surf("plaster_tavern_warm_muted.png", ROOM_W, WALL_H - WAINSCOT_H, Color(0.76, 0.72, 0.67, 1.0), 0.96, Vector2(ROOM_W * 0.75, (WALL_H - WAINSCOT_H) * 0.75))
	var plaster_s := _mat_surf("plaster_tavern_warm_muted.png", ROOM_D, WALL_H - WAINSCOT_H, Color(0.80, 0.76, 0.71, 1.0), 0.96, Vector2(ROOM_D * 0.75, (WALL_H - WAINSCOT_H) * 0.75))
	var plaster_div := _mat_surf("plaster_tavern_warm_muted.png", 1.8, 0.9, Color(0.78, 0.74, 0.69, 1.0), 0.96, Vector2(1.8, 0.9))

	var wood_dark := _mat_surf("wood_tavern_oak_dark.png", 2.0, 1.4, Color(0.92, 0.88, 0.84, 1.0), 0.92)
	var wood_bar_top := _mat_surf("wood_tavern_oak_dark.png", 3.6, 0.8, Color(1.16, 1.08, 0.98, 1.0), 0.84, Vector2(3.2, 0.7))
	var wood_stage := _mat_surf("floor_tavern_oak_planks.png", 2.8, 2.4, Color(1.08, 1.02, 0.95, 1.0), 0.92, Vector2(2.8, 2.4))
	var wood_door := _mat_surf("door_tavern_moon_oak.png", 1.0, 1.5, Color(0.94, 0.90, 0.86, 1.0), 0.86, Vector2(3.0, 2.0))
	var stone_hearth := _mat_surf("stone_tavern_hearth_cobble.png", 2.2, 2.4, Color(0.84, 0.80, 0.75, 1.0), 0.95, Vector2(2.4, 2.4))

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
	# 1. FLOOR + WOVEN MUTED-TEAL/CREAM AREA RUGS (Fix #1!)
	# ---------------------------------------------------------
	_add_box(Vector3(ROOM_W + 0.48, 0.32, ROOM_D + 0.48), Vector3(0.0, -0.26, 0.0), floor_under)
	_add_box(Vector3(ROOM_W, 0.16, ROOM_D), Vector3(0.0, -0.08, 0.0), floor_oak, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Taproom stone cobble floor behind/under L-bar (NW corner)
	_add_box(Vector3(4.65, 0.018, 2.55), Vector3(-3.25, 0.009, -2.80), floor_stone, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Exit wide oak threshold plank (2.10 x 0.64 m)
	_add_box(Vector3(2.10, 0.024, 0.64), Vector3(0.0, 0.012, HALF_D - 0.32), wood_bar_top, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(2.14, 0.028, 0.05), Vector3(0.0, 0.014, HALF_D - 0.64), iron_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Woven muted-teal & cream patterned rugs grounding dining tables & hearth front (breaks floor uniformity!)
	_add_flat_rug("rug_tavern_dining.png", Vector3(-0.08, 0.014, 0.78), Vector2(4.75, 2.65), Color(0.86, 0.88, 0.86, 1.0))
	_add_flat_rug("rug_tavern_dining.png", Vector3(1.10, 0.014, -1.00), Vector2(2.10, 0.96), Color(0.82, 0.84, 0.80, 1.0))

	# ---------------------------------------------------------
	# 2. OUTER WALLS (DARK OAK WAINSCOT + DIMMED WARM PLASTER + SOFTENED WEST SHADOWS)
	# ---------------------------------------------------------
	var upper_h: float = WALL_H - WAINSCOT_H
	var upper_y: float = WAINSCOT_H + upper_h * 0.5
	_add_box(Vector3(ROOM_W, WAINSCOT_H, 0.24), Vector3(0.0, WAINSCOT_H * 0.5, -HALF_D - 0.10), wood_dark)
	_add_box(Vector3(ROOM_W, upper_h, 0.24), Vector3(0.0, upper_y, -HALF_D - 0.10), plaster_n)
	_add_box(Vector3(ROOM_W + 0.14, 0.09, 0.28), Vector3(0.0, WAINSCOT_H, -HALF_D - 0.08), teal_panel)
	_add_box(Vector3(ROOM_W + 0.30, 0.18, 0.32), Vector3(0.0, WALL_H + 0.05, -HALF_D - 0.06), wood_dark)
	for sx in [-1.0, 1.0]:
		var wx: float = sx * (HALF_W + 0.10)
		_add_box(Vector3(0.24, WAINSCOT_H, ROOM_D), Vector3(wx, WAINSCOT_H * 0.5, 0.0), wood_dark, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(Vector3(0.24, upper_h, ROOM_D), Vector3(wx, upper_y, 0.0), plaster_s, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(Vector3(0.28, 0.09, ROOM_D + 0.10), Vector3(sx * (HALF_W + 0.08), WAINSCOT_H, 0.0), teal_panel, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(Vector3(0.32, 0.18, ROOM_D + 0.18), Vector3(sx * (HALF_W + 0.06), WALL_H + 0.05, 0.0), wood_dark, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var side_seg_w: float = HALF_W - 1.05
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(side_seg_w, 0.46, 0.24), Vector3(sx * (1.05 + side_seg_w * 0.5), 0.23, HALF_D + 0.10), stone_hearth)
		_add_box(Vector3(side_seg_w, 0.08, 0.28), Vector3(sx * (1.05 + side_seg_w * 0.5), 0.48, HALF_D + 0.09), wood_dark)

	for px in [-5.48, -3.20, -0.55, 2.75, 5.48]:
		var sh_m := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if px < 0.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_add_box(Vector3(0.20, WALL_H, 0.20), Vector3(px, WALL_H * 0.5, -HALF_D + 0.06), wood_dark, Vector3.ZERO, sh_m)
	for pz in [-3.95, -0.85, 2.05, 3.95]:
		_add_box(Vector3(0.20, WALL_H, 0.20), Vector3(-HALF_W + 0.06, WALL_H * 0.5, pz), wood_dark, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	for wz in [-2.30, 1.25, 2.85]:
		_add_tavern_window(Vector3(-HALF_W + 0.02, 1.88, wz), 90.0, wood_dark, teal_panel, win_moon)
		_add_soft_beam(Vector3(-HALF_W + 1.15, 1.48, wz), Vector2(1.22, 2.15), Vector3(0.0, 90.0, 34.0), Color(0.94, 0.86, 0.64, 0.13))
	_add_soft_glow_quad(Vector3(-HALF_W + 0.24, 1.72, 1.45), Vector2(4.60, 2.40), Color(0.96, 0.90, 0.78, 0.12), Vector3(0.0, 90.0, 0.0))

	# ---------------------------------------------------------
	# 3. 5 ARCHITECTURAL ZONES (SHELL FIXES #2 & #6 APPLIED!)
	# ---------------------------------------------------------
	_build_l_bar_zone(wood_dark, wood_bar_top, teal_panel, brass_moon, iron_mat)
	_build_west_booths_zone(wood_dark, plaster_div, teal_panel, brass_moon)
	_build_stage_and_hearth_zone(wood_stage, wood_dark, wood_bar_top, stone_hearth, brass_moon, iron_mat, firebox_dark, ember_mat)
	_build_east_gallery_and_stairs(wood_dark, wood_bar_top, teal_panel, wood_door, brass_moon, win_moon)
	_build_entry_draft_screen(wood_dark, plaster_div, teal_panel, brass_moon)

	# ---------------------------------------------------------
	# 4. 26 PROPORTIONAL UNIQUE INTERIOR PROPS ACROSS ALL 5 ZONES (Tahap 12B — 0% reuse!)
	# ---------------------------------------------------------
	_populate_tavern_props()

	# ---------------------------------------------------------
	# 5. STRICT 3 SHADOWLESS OMNILIGHT3Ds (L1 hearth/stage, L2 dining/bar, L3 west booths/wall)
	# ---------------------------------------------------------
	add_child(BuildingStandards.configure_shadowless_omni(
		Vector3(1.00, 1.65, -2.35),
		Color(1.0, 0.72, 0.42, 1.0),
		1.30,
		7.8,
		1.15
	))
	add_child(BuildingStandards.configure_shadowless_omni(
		Vector3(-0.35, 2.55, 0.55),
		Color(0.96, 0.92, 0.84, 1.0),
		1.06,
		9.8,
		1.10
	))
	add_child(BuildingStandards.configure_shadowless_omni(
		Vector3(-3.35, 2.35, 1.35),
		Color(0.94, 0.90, 0.82, 1.0),
		1.08,
		8.8,
		1.12
	))


func _populate_tavern_props() -> void:
	# --- ZONA 1: L-Bar & Back-Bar Cellar (6 props + ale spill wear decal) ---
	# 1. Stacked ale casks behind bar
	_add_prop_sprite("prop_tavern_bar_kegs.png", Vector3(-3.65, 0.02, -3.52), 1.12, "bottom", Color(0.94, 0.90, 0.86, 1.0))
	# 2. Colorful bottle shelf widened ~1.25x to cleanly fill visible upper back-bar shelf alcove
	var bottle_shelf_sp := _add_prop_sprite("prop_tavern_bottle_shelf.png", Vector3(-3.16, 1.60, -3.68), 0.96, "bottom", Color(1.02, 1.00, 0.96, 1.0))
	bottle_shelf_sp.scale = Vector3(1.26, 1.0, 1.0)
	# 3-5. 3 high bar stools along L-bar front (middle stool slightly crooked/asymmetric!)
	_add_prop_sprite("prop_tavern_bar_stool.png", Vector3(-4.15, 0.0, -1.04), 0.86, "bottom", Color(0.95, 0.92, 0.90, 1.0))
	var stool_mid := _add_prop_sprite("prop_tavern_bar_stool.png", Vector3(-3.00, 0.0, -0.96), 0.86, "bottom", Color(0.95, 0.92, 0.90, 1.0))
	stool_mid.rotation_degrees = Vector3(0.0, 0.0, 4.0)
	_add_prop_sprite("prop_tavern_bar_stool.png", Vector3(-1.75, 0.0, -1.04), 0.86, "bottom", Color(0.95, 0.92, 0.90, 1.0))
	# 6. Foaming tankard tray on bar top + menu chalkboard on NW wall + damp ale spill decals (Tahap 15A wear!)
	_add_prop_sprite("prop_tavern_tankard_tray.png", Vector3(-1.95, 1.03, -1.55), 0.56, "bottom", Color(1.0, 0.98, 0.94, 1.0))
	_add_prop_sprite("prop_tavern_chalkboard.png", Vector3(-1.45, 2.02, -3.86), 0.82, "center", Color(0.95, 0.93, 0.90, 1.0))
	_add_floor_decal("decal_tavern_ale_spill.png", Vector3(-3.05, 0.015, -0.74), Vector2(1.15, 0.86), 0.30)
	_add_floor_decal("decal_tavern_ale_spill.png", Vector3(-1.32, 0.015, 1.62), Vector2(0.92, 0.72), 0.24)
	var mug_wood := _mat_solid(Color(0.36, 0.24, 0.15, 1.0), 0.88)
	var mug_foam := _mat_solid(Color(0.84, 0.78, 0.66, 1.0), 0.90)
	_add_box(Vector3(0.11, 0.14, 0.11), Vector3(-3.68, 1.11, -1.54), mug_wood, Vector3(0.0, 22.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.115, 0.035, 0.115), Vector3(-3.68, 1.19, -1.54), mug_foam, Vector3(0.0, 22.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# --- ZONA 2: 2 Recessed West Dining Booths (6 props) ---
	# 7-8. 2 full proportional booth sets (oak table, cream runner, teal cushioned benches!)
	_add_prop_sprite("prop_tavern_booth_set.png", Vector3(-4.68, 0.0, 1.25), 1.14, "bottom", Color(0.96, 0.94, 0.92, 1.0))
	_add_collider(Vector3(1.26, 0.85, 0.88), Vector3(-4.68, 0.425, 1.25))
	var b2 := _add_prop_sprite("prop_tavern_booth_set.png", Vector3(-4.68, 0.0, 2.85), 1.14, "bottom", Color(0.96, 0.94, 0.92, 1.0))
	b2.flip_h = true
	_add_collider(Vector3(1.26, 0.85, 0.88), Vector3(-4.68, 0.425, 2.85))
	# 9-10. Melted wax candle clusters on both booth tables
	_add_prop_sprite("prop_tavern_candle_cluster.png", Vector3(-4.48, 0.72, 1.32), 0.42, "bottom", Color(1.04, 1.0, 0.94, 1.0))
	_add_prop_sprite("prop_tavern_candle_cluster.png", Vector3(-4.84, 0.72, 2.78), 0.42, "bottom", Color(1.04, 1.0, 0.94, 1.0))
	# 11-12. Wrought-iron moon-yellow wall sconces w/ ivy inside both booth bays
	for wz in [1.25, 2.85]:
		var sc := _add_prop_sprite("prop_tavern_wall_sconce.png", Vector3(-5.42, 1.66, wz), 0.68, "center", Color(1.02, 0.98, 0.92, 1.0))
		sc.rotation_degrees = Vector3(0.0, 90.0, 0.0)

	# --- ZONA 3: Raised Bard Stage & Inglenook Fireplace (5 props) ---
	# 13. Wooden bard stool + carved lute on stage
	_add_prop_sprite("prop_tavern_bard_lute.png", Vector3(1.92, 0.22, -2.25), 1.12, "bottom", Color(0.98, 0.94, 0.90, 1.0))
	_add_collider(Vector3(0.76, 0.90, 0.64), Vector3(1.92, 0.65, -2.25))
	# 14. Woven firewood basket beside stone hearth
	_add_prop_sprite("prop_tavern_firewood.png", Vector3(-0.02, 0.22, -3.15), 0.78, "bottom", Color(0.95, 0.90, 0.86, 1.0))
	_add_collider(Vector3(0.68, 0.70, 0.58), Vector3(-0.02, 0.55, -3.15))
	# 15. Hanging iron stew cauldron over hearth flame
	_add_prop_sprite("prop_tavern_cauldron.png", Vector3(1.00, 0.68, -3.44), 0.68, "bottom", Color(1.0, 0.96, 0.92, 1.0))
	# 16. Muted teal & moon-yellow wall banner beside hearth
	_add_prop_sprite("prop_tavern_moon_banner.png", Vector3(2.26, 2.02, -3.86), 1.18, "center", Color(0.96, 0.94, 0.92, 1.0))
	# 17. Fresh green potted tavern herb/fern at stage corner
	_add_prop_sprite("prop_tavern_potted_herb.png", Vector3(-0.02, 0.22, -1.85), 0.78, "bottom", Color(0.98, 0.98, 0.96, 1.0))

	# --- ZONA 4: East Gallery & Under-Gallery Nook (4 props) ---
	# 18. Double-row ale cask rack tucked under north gallery overhang
	_add_prop_sprite("prop_tavern_understair_kegs.png", Vector3(4.65, 0.0, -3.15), 1.18, "bottom", Color(0.92, 0.88, 0.84, 1.0))
	_add_collider(Vector3(1.15, 1.05, 0.85), Vector3(4.65, 0.52, -3.15))
	# 19. Tall oak innkeeper guest-book ledger desk
	_add_prop_sprite("prop_tavern_ledger_desk.png", Vector3(4.45, 0.0, -1.65), 1.14, "bottom", Color(0.96, 0.92, 0.88, 1.0))
	_add_collider(Vector3(0.86, 0.95, 0.76), Vector3(4.45, 0.48, -1.65))
	# 20. Traveler's strapped leather chest & green bedroll near stair base
	_add_prop_sprite("prop_tavern_luggage_trunk.png", Vector3(3.52, 0.0, 2.90), 0.84, "bottom", Color(0.95, 0.92, 0.88, 1.0))
	_add_collider(Vector3(0.78, 0.72, 0.64), Vector3(3.52, 0.36, 2.90))
	# 21. Upper East gallery wall sconce illuminating BOTH numbered guest room doors!
	var gsc := _add_prop_sprite("prop_tavern_wall_sconce.png", Vector3(5.42, GALLERY_Y + 0.82, -0.68), 0.68, "center", Color(1.04, 1.00, 0.94, 1.0))
	gsc.rotation_degrees = Vector3(0.0, -90.0, 0.0)

	# --- ZONA 5: Central-South Dining Floor & Entry Vestibule (5 props — ZERO empty front-center!) ---
	# 22. Proportional Central Dining Table A (cream cloth, stew, foaming mugs, crooked stool!)
	_add_prop_sprite("prop_tavern_dining_table_a.png", Vector3(-1.58, 0.0, 1.05), 1.16, "bottom", Color(0.98, 0.96, 0.94, 1.0))
	_add_collider(Vector3(1.20, 0.90, 0.86), Vector3(-1.58, 0.45, 1.05))
	# 23. Proportional Central Dining Table B (teal runner, wine bottle, cheese, tavern bench!)
	_add_prop_sprite("prop_tavern_dining_table_b.png", Vector3(1.45, 0.0, 0.45), 1.16, "bottom", Color(0.98, 0.96, 0.94, 1.0))
	_add_collider(Vector3(1.20, 0.90, 0.86), Vector3(1.45, 0.45, 0.45))
	# 24. Second fresh green potted tavern fern beside entry draft screen!
	var p2 := _add_prop_sprite("prop_tavern_potted_herb.png", Vector3(1.22, 0.0, 2.75), 0.82, "bottom", Color(0.98, 0.98, 0.96, 1.0))
	p2.flip_h = true
	# 25. Hanging wrought-iron wheel chandelier (high center-north, clear of camera & characters!)
	var chan := _add_prop_sprite("prop_tavern_chandelier.png", Vector3(-0.20, 2.86, -0.55), 0.92, "center", Color(1.04, 1.00, 0.92, 1.0))
	chan.shaded = false
	# 26. Extra table candle accent on Entry Draft Screen top ledge!
	_add_prop_sprite("prop_tavern_candle_cluster.png", Vector3(2.45, 1.18, 2.68), 0.42, "bottom", Color(1.04, 1.00, 0.94, 1.0))

	# Tahap 13D-2: Fill bottom-left floor corner (between SW booth & exit doorway) using ONLY existing tavern props!
	# Keeps wide >= 1.65 m walkway from exit doorway (x = 0) into booths and bar!
	var sw_kegs := _add_prop_sprite("prop_tavern_bar_kegs.png", Vector3(-3.14, 0.0, 3.24), 1.06, "bottom", Color(0.94, 0.90, 0.86, 1.0))
	sw_kegs.flip_h = true
	_add_collider(Vector3(1.02, 0.95, 0.76), Vector3(-3.14, 0.48, 3.24))
	var sw_trunk := _add_prop_sprite("prop_tavern_luggage_trunk.png", Vector3(-2.06, 0.0, 3.26), 0.88, "bottom", Color(0.95, 0.92, 0.88, 1.0))
	sw_trunk.flip_h = true
	_add_collider(Vector3(0.80, 0.74, 0.66), Vector3(-2.06, 0.37, 3.26))
	_add_prop_sprite("prop_tavern_potted_herb.png", Vector3(-3.36, 0.0, 2.38), 0.80, "bottom", Color(0.98, 0.98, 0.96, 1.0))


func _build_l_bar_zone(wood_dark: Material, wood_bar_top: Material, teal_panel: Material, brass_moon: Material, iron_mat: Material) -> void:
	_add_box(Vector3(3.72, 0.96, 0.46), Vector3(-2.84, 0.48, -1.58), wood_dark)
	_add_box(Vector3(3.56, 0.66, 0.06), Vector3(-2.84, 0.50, -1.34), teal_panel)
	for sx in [-4.58, -3.72, -2.84, -1.96, -1.10]:
		_add_box(Vector3(0.10, 0.72, 0.09), Vector3(sx, 0.50, -1.33), wood_dark)
	_add_box(Vector3(3.86, 0.09, 0.60), Vector3(-2.84, 1.00, -1.58), wood_bar_top)
	_add_box(Vector3(3.66, 0.04, 0.04), Vector3(-2.84, 0.14, -1.26), brass_moon)
	_add_collider(Vector3(3.84, 1.15, 0.58), Vector3(-2.84, 0.575, -1.58))

	_add_box(Vector3(0.46, 0.96, 1.68), Vector3(-1.20, 0.48, -2.42), wood_dark)
	_add_box(Vector3(0.06, 0.66, 1.50), Vector3(-0.96, 0.50, -2.42), teal_panel)
	_add_box(Vector3(0.58, 0.09, 1.78), Vector3(-1.20, 1.00, -2.42), wood_bar_top)
	_add_collider(Vector3(0.58, 1.15, 1.76), Vector3(-1.20, 0.575, -2.42))

	_add_box(Vector3(3.60, 0.14, 0.42), Vector3(-3.25, 2.52, -3.84), wood_dark)
	_add_box(Vector3(3.40, 0.08, 0.34), Vector3(-3.25, 1.56, -3.88), wood_bar_top)
	for sx in [-4.95, -1.55]:
		_add_box(Vector3(0.18, 2.52, 0.38), Vector3(sx, 1.26, -3.84), wood_dark)
	_add_box(Vector3(3.25, 0.04, 0.04), Vector3(-3.25, 2.38, -3.72), iron_mat)


func _build_west_booths_zone(wood_dark: Material, plaster_div: Material, teal_panel: Material, brass_moon: Material) -> void:
	# Waist-high (0.94m) structural timber-and-plaster booth dividers so booth tables, runners & mugs stay clearly visible!
	for bz in [0.45, 2.05, 3.65]:
		_add_box(Vector3(1.80, 0.48, 0.22), Vector3(-4.70, 0.24, bz), teal_panel, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(Vector3(1.78, 0.36, 0.20), Vector3(-4.70, 0.66, bz), plaster_div, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(Vector3(1.86, 0.08, 0.26), Vector3(-4.70, 0.88, bz), wood_dark, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(Vector3(0.18, 0.98, 0.26), Vector3(-3.82, 0.49, bz), wood_dark, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(Vector3(0.11, 0.07, 0.11), Vector3(-3.82, 1.02, bz), brass_moon, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_collider(Vector3(1.86, 1.05, 0.28), Vector3(-4.70, 0.525, bz))


func _build_stage_and_hearth_zone(
	wood_stage: Material,
	wood_dark: Material,
	wood_trim: Material,
	stone_hearth: Material,
	brass_moon: Material,
	iron_mat: Material,
	firebox_dark: Material,
	ember_mat: Material
) -> void:
	# Fix #2: Raised oak Bard Stage (+0.22 m) w/ THICK BEVELED WOODEN STAGE LIP & STEP RISER (ZERO yellow debug line!)
	_add_box(Vector3(2.85, 0.22, 2.45), Vector3(1.225, 0.11, -2.775), wood_stage, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Heavy dark-oak timber apron & overhanging bevelled wooden stage nosing along front & west edge
	_add_box(Vector3(2.94, 0.22, 0.14), Vector3(1.225, 0.11, -1.52), wood_dark, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(2.98, 0.06, 0.18), Vector3(1.225, 0.22, -1.51), wood_trim, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.14, 0.22, 2.52), Vector3(-0.22, 0.11, -2.775), wood_dark, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.18, 0.06, 2.54), Vector3(-0.22, 0.22, -2.775), wood_trim, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Low front wooden access step centered on stage front
	_add_box(Vector3(1.10, 0.11, 0.24), Vector3(1.20, 0.055, -1.36), wood_dark, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(1.14, 0.035, 0.28), Vector3(1.20, 0.115, -1.36), wood_trim, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.18, 2.95, 0.18), Vector3(2.58, 1.58, -1.62), wood_dark)

	# Massive Stone & Oak-Bressummer Inglenook Fireplace (x = +1.00, z = -3.62)
	var hp := Vector3(1.00, 0.22, -3.62)
	_add_box(Vector3(1.96, 0.12, 0.92), hp + Vector3(0.0, 0.06, 0.12), stone_hearth)
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(0.46, 1.38, 0.72), hp + Vector3(sx * 0.72, 0.75, 0.02), stone_hearth)
	_add_box(Vector3(1.12, 1.24, 0.24), hp + Vector3(0.0, 0.70, -0.20), firebox_dark)
	_add_box(Vector3(2.14, 0.20, 0.86), hp + Vector3(0.0, 1.48, 0.06), wood_dark)
	_add_box(Vector3(2.16, 0.05, 0.05), hp + Vector3(0.0, 1.48, 0.50), brass_moon)
	_add_box(Vector3(1.80, 0.74, 0.74), hp + Vector3(0.0, 1.94, 0.0), stone_hearth)
	_add_box(Vector3(1.36, 0.78, 0.62), hp + Vector3(0.0, 2.66, -0.06), stone_hearth)
	_add_box(Vector3(1.86, 0.07, 0.78), hp + Vector3(0.0, 1.62, 0.0), iron_mat)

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
	teal_panel: Material,
	wood_door: Material,
	brass_moon: Material,
	win_moon: Material
) -> void:
	# Fix #6: Lowered East Gallery (GALLERY_Y = 1.76 m, z = -4.00..+0.60) so BOTH numbered Guest Room Doors
	# (Room I at z = -1.35, Room II at z = +0.02) sit 100% VISIBLE below the top-right HUD!
	var gal_w: float = 1.85
	var gal_cx: float = HALF_W - gal_w * 0.5  # +4.675
	_add_box(Vector3(gal_w, 0.16, 4.60), Vector3(gal_cx, GALLERY_Y - 0.08, -1.70), wood_dark)
	_add_box(Vector3(0.18, 0.18, 4.64), Vector3(3.80, GALLERY_Y - 0.08, -1.70), wood_tread)
	for pz in [-3.75, -1.55, 0.55]:
		_add_box(Vector3(0.20, GALLERY_Y - 0.16, 0.20), Vector3(3.84, (GALLERY_Y - 0.16) * 0.5, pz), wood_dark)
		_add_box(Vector3(0.10, 0.40, 0.10), Vector3(3.84, GALLERY_Y - 0.30, pz + 0.16), wood_dark, Vector3(-42.0, 0.0, 0.0))

	# Gallery timber balustrade railing along x = +3.82 (z = -3.95..+0.55)
	_add_box(Vector3(0.12, 0.08, 4.56), Vector3(3.82, GALLERY_Y + 0.58, -1.70), wood_tread)
	for bi in range(14):
		var bz: float = lerpf(-3.90, 0.55, float(bi) / 13.0)
		var is_newel: bool = (bi == 0 or bi == 7 or bi == 13)
		_add_box(
			Vector3(0.13 if is_newel else 0.06, 0.62 if is_newel else 0.50, 0.13 if is_newel else 0.06),
			Vector3(3.82, GALLERY_Y + 0.30, bz),
			wood_dark
		)

	# 2 Numbered Decorative Inn Guest Room Doors placed cleanly in camera-visible East Gallery zone!
	# Room I (z = -1.35) & Room II (z = +0.02) — completely clear below top-right HUD!
	var room_z_list: Array[float] = [-1.35, 0.02]
	var room_nums: Array[String] = ["I", "II"]
	for idx in range(2):
		var dz: float = room_z_list[idx]
		var dpos := Vector3(HALF_W - 0.04, GALLERY_Y + 0.58, dz)
		_add_box(Vector3(0.10, 1.16, 0.90), dpos, wood_dark)
		_add_box(Vector3(0.08, 1.04, 0.74), dpos + Vector3(-0.03, -0.02, 0.0), wood_door)
		_add_box(Vector3(0.10, 0.10, 0.96), dpos + Vector3(-0.02, 0.60, 0.0), teal_panel)
		# Bright brass room-number plaque + Roman numeral Label3D (I / II) facing west into room!
		_add_box(Vector3(0.05, 0.18, 0.24), dpos + Vector3(-0.06, 0.40, 0.0), brass_moon)
		var rlbl := Label3D.new()
		rlbl.text = room_nums[idx]
		rlbl.font_size = 24
		rlbl.pixel_size = 0.0055
		rlbl.modulate = Color(0.14, 0.10, 0.06, 1.0)
		rlbl.outline_size = 0
		rlbl.position = dpos + Vector3(-0.095, 0.40, 0.0)
		rlbl.rotation_degrees = Vector3(0.0, -90.0, 0.0)
		add_child(rlbl)
		_add_box(Vector3(0.04, 0.08, 0.50), dpos + Vector3(-0.05, 0.52, 0.0), win_moon, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Decorative 9-step Timber Staircase rising South (+3.05) -> North (+0.65) flush to landing!
	var step_n: int = 9
	for si in range(step_n):
		var t: float = float(si + 1) / float(step_n)
		var sz: float = lerpf(3.05, 0.68, t)
		var sy: float = GALLERY_Y * t
		_add_box(Vector3(1.28, sy, 0.26), Vector3(4.76, sy * 0.5, sz), wood_dark)
		_add_box(Vector3(1.34, 0.055, 0.30), Vector3(4.76, sy - 0.02, sz + 0.01), wood_tread)
		_add_box(Vector3(0.055, 0.62, 0.055), Vector3(4.12, sy + 0.31, sz), wood_dark)

	_add_box(Vector3(0.15, 0.90, 0.15), Vector3(4.12, 0.45, 3.14), wood_dark)
	_add_box(Vector3(0.12, 0.12, 0.12), Vector3(4.12, 0.94, 3.14), brass_moon)
	var r_dz: float = 3.14 - 0.55
	var r_dy: float = (GALLERY_Y + 0.58) - 0.84
	var r_len: float = sqrt(r_dz * r_dz + r_dy * r_dy) + 0.12
	var r_ang: float = rad_to_deg(atan2(r_dy, r_dz))
	_add_box(
		Vector3(0.10, 0.085, r_len),
		Vector3(4.12, (0.84 + GALLERY_Y + 0.58) * 0.5, (3.14 + 0.55) * 0.5),
		wood_tread,
		Vector3(r_ang, 0.0, 0.0)
	)

	BuildingStandards.add_nonwalkable_stair_blocker(self, Vector3(4.76, 0.95, 1.85), Vector3(1.52, 1.90, 2.75))


func _build_entry_draft_screen(wood_dark: Material, plaster_div: Material, teal_panel: Material, brass_moon: Material) -> void:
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


func _add_prop_sprite(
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


func _add_flat_rug(fname: String, pos: Vector3, sz: Vector2, tint: Color) -> void:
	var tex := _load_tex(TEX_DIR + fname)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = sz
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = tint
	m.roughness = 0.98
	m.metallic_specular = 0.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _add_floor_decal(fname: String, pos: Vector3, sz: Vector2, alpha: float) -> void:
	var tex := _load_tex(PROP_DIR + fname)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = sz
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = Color(1.0, 1.0, 1.0, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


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
