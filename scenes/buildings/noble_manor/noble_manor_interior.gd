extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const PROP_DIR := "res://assets/buildings/props/"

# Noble Manor House (noble_manor) Tahap 10B — Shell Fixes #1, #3, #4 + Unique Manor Props (0% library reuse)
const ROOM_W := 11.00
const ROOM_D := 8.20
const HALF_W := ROOM_W * 0.5   # 5.50
const HALF_D := ROOM_D * 0.5   # 4.10
const WALL_H := 3.10
const WAINSCOT_H := 0.98
const LANDING_Y := 1.92

@onready var walk_bounds: Node = $WalkBounds
@onready var camera_config: Node = $CameraConfig

var _tex_cache: Dictionary = {}


func _ready() -> void:
	walk_bounds.set_meta(&"min_xz", Vector2(-4.90, -2.15))
	walk_bounds.set_meta(&"max_xz", Vector2(4.90, 3.62))

	camera_config.set_meta(&"min_cam", Vector2(-0.35, -0.35))
	camera_config.set_meta(&"max_cam", Vector2(0.35, 0.35))
	camera_config.set_meta(&"camera_offset", Vector3(0.0, 16.2, 34.4))
	camera_config.set_meta(&"look_offset", Vector3(0.0, 2.02, -0.55))

	_build_interior()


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
	explicit_uv: Vector2 = Vector2.ZERO,
	dir: String = TEX_DIR
) -> StandardMaterial3D:
	var tex := _load_tex(dir + fname)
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
	m.metallic_specular = 0.0 if metallic == 0.0 else 0.45
	return m


func _build_interior() -> void:
	# Shell Fix #1 & #3: Brighter readable stone floor/walls + visible dark burgundy runner w/ gold border
	var floor_stone := _mat_surf("floor_manor_stone_dark.png", ROOM_W, ROOM_D, Color(0.96, 0.94, 0.92, 1.0), 0.96)
	var carpet_len: float = 7.22  # z = -3.36..+3.86 (meets hearth apron corner & exit cleanly!)
	var carpet_burg := _mat_surf("carpet_manor_burgundy.png", 1.80, carpet_len, Color(0.68, 0.56, 0.60, 1.0), 0.98, Vector2(1.0, carpet_len / 2.0))
	var rush_mat := _mat_surf("mat_rush_woven.png", 2.00, 0.68, Color(0.50, 0.44, 0.42, 1.0), 0.98)

	var wall_stone_n := _mat_surf("stone_manor_dark_warm.png", ROOM_W, WALL_H - WAINSCOT_H, Color(0.84, 0.80, 0.78, 1.0), 0.95)
	var wall_stone_s := _mat_surf("stone_manor_dark_warm.png", ROOM_D, WALL_H - WAINSCOT_H, Color(0.86, 0.82, 0.80, 1.0), 0.95)
	var stone_trim := _mat_surf("stone_manor_dark_warm.png", 2.0, 0.8, Color(0.94, 0.89, 0.85, 1.0), 0.93)
	var stone_dark_box := _mat_surf("stone_manor_dark_warm.png", 1.8, 1.2, Color(0.42, 0.38, 0.36, 1.0), 0.96)

	var ebony_panel_n := _mat_surf("wood_manor_ebony_panel.png", ROOM_W, WAINSCOT_H, Color(1.06, 1.00, 0.96, 1.0), 0.92)
	var ebony_panel_s := _mat_surf("wood_manor_ebony_panel.png", ROOM_D, WAINSCOT_H, Color(1.04, 0.98, 0.94, 1.0), 0.92)
	var ebony_solid := _mat_surf("wood_manor_ebony_panel.png", 1.6, 1.2, Color(1.10, 1.02, 0.96, 1.0), 0.90)
	var ebony_tread := _mat_surf("wood_manor_ebony_panel.png", 1.2, 0.6, Color(1.28, 1.18, 1.08, 1.0), 0.90)
	var gold_mute := _mat_solid(Color(0.68, 0.56, 0.30, 1.0), 0.42, 0.54)
	var cream_linen := _mat_solid(Color(0.68, 0.64, 0.56, 1.0), 0.95, 0.0)
	var iron_mat := _mat_solid(Color(0.14, 0.15, 0.19, 1.0), 0.48, 0.66)

	var win_warm := _mat_surf("window_leaded_glass.png", 1.0, 1.0, Color(0.88, 0.72, 0.48, 1.0), 0.30, Vector2(1.0, 1.8))
	win_warm.emission_enabled = true
	win_warm.emission = Color(0.92, 0.58, 0.24, 1.0)
	win_warm.emission_energy_multiplier = 0.28

	# ---------------------------------------------------------
	# 1. FLOOR & BURGUNDY RUNNER (ZERO debug boxes!)
	# ---------------------------------------------------------
	_add_box(Vector3(ROOM_W + 0.48, 0.32, ROOM_D + 0.48), Vector3(0.0, -0.26, 0.0), stone_dark_box)
	_add_box(Vector3(ROOM_W, 0.16, ROOM_D), Vector3(0.0, -0.08, 0.0), floor_stone, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Desaturated wine-burgundy runner connects cleanly from hearth apron (-3.36) to exit mat (+3.86)
	_add_box(Vector3(1.80, 0.018, carpet_len), Vector3(0.0, 0.009, 0.25), carpet_burg, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(2.00, 0.022, 0.68), Vector3(0.0, 0.011, HALF_D - 0.34), rush_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# ---------------------------------------------------------
	# 2. WALLS, EBONY LINENFOLD WAINSCOT, GOTHIC PIERS & CORBELS
	# ---------------------------------------------------------
	var upper_h: float = WALL_H - WAINSCOT_H
	var upper_cy: float = WAINSCOT_H + upper_h * 0.5
	# North wall
	_add_box(Vector3(ROOM_W + 0.32, WAINSCOT_H, 0.28), Vector3(0.0, WAINSCOT_H * 0.5, -HALF_D - 0.12), ebony_panel_n)
	_add_box(Vector3(ROOM_W + 0.32, upper_h, 0.28), Vector3(0.0, upper_cy, -HALF_D - 0.12), wall_stone_n)
	_add_box(Vector3(ROOM_W + 0.36, 0.10, 0.34), Vector3(0.0, WAINSCOT_H, -HALF_D - 0.06), ebony_tread)
	_add_box(Vector3(ROOM_W + 0.42, 0.16, 0.42), Vector3(0.0, WALL_H + 0.04, -HALF_D - 0.04), stone_trim)

	# West & East walls
	for sx in [-1.0, 1.0]:
		var wx: float = sx * (HALF_W + 0.12)
		_add_box(Vector3(0.28, WAINSCOT_H, ROOM_D + 0.32), Vector3(wx, WAINSCOT_H * 0.5, 0.0), ebony_panel_s)
		_add_box(Vector3(0.28, upper_h, ROOM_D + 0.32), Vector3(wx, upper_cy, 0.0), wall_stone_s)
		_add_box(Vector3(0.34, 0.10, ROOM_D + 0.36), Vector3(sx * (HALF_W + 0.06), WAINSCOT_H, 0.0), ebony_tread)
		_add_box(Vector3(0.42, 0.16, ROOM_D + 0.42), Vector3(sx * (HALF_W + 0.04), WALL_H + 0.04, 0.0), stone_trim)

	# Engaged Gothic stone wall piers + ebony corbel brackets
	for px in [-5.24, -3.22, -0.10, 1.48, 5.24]:
		_add_box(Vector3(0.26, WALL_H - 0.06, 0.22), Vector3(px, (WALL_H - 0.06) * 0.5, -HALF_D + 0.04), stone_trim)
		_add_box(Vector3(0.34, 0.18, 0.30), Vector3(px, WALL_H - 0.18, -HALF_D + 0.10), ebony_solid)
	for sx in [-1.0, 1.0]:
		for pz in [-2.85, -0.20, 2.75]:
			_add_box(Vector3(0.22, WALL_H - 0.06, 0.26), Vector3(sx * (HALF_W - 0.04), (WALL_H - 0.06) * 0.5, pz), stone_trim)
			_add_box(Vector3(0.30, 0.18, 0.34), Vector3(sx * (HALF_W - 0.10), WALL_H - 0.18, pz), ebony_solid)

	# 2 West Gothic lancet pointed-arch windows + subtle soft additive moonlight shafts (ZERO extra lights!)
	for wz in [-1.55, 1.25]:
		_add_gothic_lancet_window(Vector3(-HALF_W + 0.02, 1.12, wz), 90.0, Vector2(0.72, 1.56), stone_trim, win_warm)
		_add_moonlight_beam(Vector3(-4.15, 1.02, wz), Vector2(1.55, 2.75), Vector3(-62.0, -90.0, 0.0), 0.09)

	# Wide East mullioned bay alcove window framing Lord Valerian's study + cool soft additive moonlight shaft
	_add_east_bay_alcove(Vector3(HALF_W - 0.02, 1.04, 1.55), stone_trim, ebony_solid, win_warm)
	_add_moonlight_beam(Vector3(3.85, 1.08, 1.55), Vector2(2.15, 3.20), Vector3(-58.0, 90.0, 0.0), 0.13)

	# ---------------------------------------------------------
	# 3. BUILT-IN MONUMENTAL GOTHIC FIREPLACE (NW: x = -1.65, z = -3.86) + FRAMED CREST (Fix #4!)
	# ---------------------------------------------------------
	_build_gothic_fireplace(Vector3(-1.65, 0.0, -3.86), stone_trim, stone_dark_box, ebony_solid, ebony_tread)

	# ---------------------------------------------------------
	# 4. BUILT-IN GRAND DECORATIVE STAIRCASE (NE: x = +1.65..+5.25, BLOKIR!)
	# ---------------------------------------------------------
	_build_grand_staircase(ebony_solid, ebony_tread, carpet_burg, stone_trim, gold_mute)

	# ---------------------------------------------------------
	# 5. TAHAP 10B + 13D-2 UNIQUE PROPS (0% reuse of library props!)
	# ---------------------------------------------------------
	_build_dining_area(ebony_solid, ebony_tread, cream_linen, iron_mat)
	_build_silver_sideboard(Vector3(-4.15, 0.0, -3.56), ebony_solid, ebony_tread)
	_build_portrait_gallery()
	_build_study_corner(Vector3(3.95, 0.0, 1.72), ebony_solid, ebony_tread)
	_build_front_left_lounge(ebony_solid, ebony_tread, carpet_burg)
	_build_candelabras()

	# ---------------------------------------------------------
	# 6. LOW SOUTH CUTAWAY WALL (0.44m) + OPEN 2.00m EXIT DOORWAY
	# ---------------------------------------------------------
	var seg_w: float = HALF_W - 1.00
	for sx in [-1.0, 1.0]:
		var seg_cx: float = sx * (1.00 + seg_w * 0.5)
		_add_box(Vector3(seg_w, 0.44, 0.26), Vector3(seg_cx, 0.22, HALF_D + 0.04), stone_dark_box)
		_add_box(Vector3(seg_w + 0.06, 0.08, 0.34), Vector3(seg_cx, 0.46, HALF_D + 0.04), ebony_tread)
		_add_box(Vector3(0.28, 0.62, 0.36), Vector3(sx * 1.14, 0.31, HALF_D + 0.04), stone_trim)
		_add_box(Vector3(0.36, 0.08, 0.42), Vector3(sx * 1.14, 0.64, HALF_D + 0.04), ebony_tread)

	# ---------------------------------------------------------
	# 7. STRICT 3 SHADOWLESS OMNILIGHT3Ds (Fix #1 — readable West wall & dining floor!)
	# ---------------------------------------------------------
	add_child(BuildingStandards.configure_shadowless_omni(Vector3(-2.55, 1.95, -2.15), Color(1.0, 0.78, 0.48, 1.0), 1.65, 10.5, 1.10))
	add_child(BuildingStandards.configure_shadowless_omni(Vector3(-0.65, 2.55, 0.95), Color(0.98, 0.90, 0.78, 1.0), 1.45, 11.8, 1.12))
	add_child(BuildingStandards.configure_shadowless_omni(Vector3(2.95, 2.35, 0.45), Color(0.96, 0.88, 0.74, 1.0), 1.40, 10.8, 1.14))


func _build_gothic_fireplace(pos: Vector3, stone_trim: Material, firebox_mat: Material, ebony_solid: Material, ebony_tread: Material) -> void:
	_add_box(Vector3(2.48, 0.14, 0.96), pos + Vector3(0.0, 0.07, 0.32), stone_trim)
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(0.56, 1.62, 0.56), pos + Vector3(sx * 0.92, 0.81, 0.0), stone_trim)
	_add_box(Vector3(2.40, 1.48, 0.52), pos + Vector3(0.0, 2.36, -0.02), stone_trim)
	_add_box(Vector3(1.30, 1.18, 0.26), pos + Vector3(0.0, 0.73, -0.14), firebox_mat)
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(0.84, 0.16, 0.22), pos + Vector3(sx * 0.34, 1.24, 0.22), stone_trim, Vector3(0.0, 0.0, -sx * 24.0))
	# Carved ebony mantelpiece shelf
	_add_box(Vector3(2.58, 0.14, 0.68), pos + Vector3(0.0, 1.66, 0.08), ebony_tread)
	# Fix #4: Replace yellow box w/ carved dark-ebony backing + framed Valerian coat-of-arms crest!
	_add_box(Vector3(0.92, 0.90, 0.08), pos + Vector3(0.0, 2.38, 0.25), ebony_solid)
	_add_prop_sprite("sign_manor_valerian_crest.png", pos + Vector3(0.0, 2.38, 0.32), 0.78, "center", Color(1.0, 0.98, 0.94, 1.0))

	# Active LayeredOrganicFlame inside hearth firebox (NO extra OmniLight!)
	var flame := LayeredOrganicFlame.new()
	flame.configure(0.82, 0.78, 0.38, false, null, 0.0)
	flame.position = pos + Vector3(0.0, 0.32, 0.06)
	add_child(flame)

	_add_collider(Vector3(2.56, 2.4, 1.06), pos + Vector3(0.0, 1.2, 0.28))


func _build_grand_staircase(ebony_solid: Material, ebony_tread: Material, carpet_burg: Material, stone_trim: Material, gold_mute: Material) -> void:
	_add_box(Vector3(3.74, 0.16, 1.25), Vector3(3.52, LANDING_Y - 0.08, -3.475), ebony_solid)
	_add_box(Vector3(3.78, 0.16, 0.18), Vector3(3.52, LANDING_Y - 0.08, -2.86), ebony_tread)
	for cx in [1.78, 5.18]:
		_add_box(Vector3(0.24, LANDING_Y - 0.16, 0.24), Vector3(cx, (LANDING_Y - 0.16) * 0.5, -2.92), stone_trim)
	_add_box(Vector3(3.70, 0.08, 0.14), Vector3(3.52, LANDING_Y + 0.58, -2.88), ebony_tread)
	for bi in range(11):
		var bx: float = lerpf(1.76, 5.24, float(bi) / 10.0)
		var is_newel: bool = (bi == 0 or bi == 10)
		_add_box(Vector3(0.13 if is_newel else 0.06, 0.62 if is_newel else 0.50, 0.13 if is_newel else 0.06), Vector3(bx, LANDING_Y + 0.29, -2.88), ebony_solid)

	var step_n: int = 10
	for si in range(step_n):
		var t: float = float(si + 1) / float(step_n)
		var sx: float = lerpf(1.82, 5.08, t)
		var sy: float = LANDING_Y * t
		_add_box(Vector3(0.32, sy, 0.72), Vector3(sx, sy * 0.5, -2.50), ebony_solid)
		_add_box(Vector3(0.36, 0.055, 0.76), Vector3(sx - 0.015, sy - 0.02, -2.50), ebony_tread)
		_add_box(Vector3(0.30, 0.025, 0.34), Vector3(sx - 0.01, sy + 0.012, -2.50), carpet_burg)
		_add_box(Vector3(0.055, 0.62, 0.055), Vector3(sx, sy + 0.31, -2.14), ebony_solid)

	_add_box(Vector3(0.16, 0.96, 0.16), Vector3(1.66, 0.48, -2.14), ebony_solid)
	_add_box(Vector3(0.14, 0.14, 0.14), Vector3(1.66, 1.00, -2.14), gold_mute)
	_add_box(Vector3(0.16, 0.74, 0.16), Vector3(5.22, LANDING_Y + 0.37, -2.14), ebony_solid)
	_add_box(Vector3(0.14, 0.14, 0.14), Vector3(5.22, LANDING_Y + 0.78, -2.14), gold_mute)

	var r_dx: float = 5.22 - 1.66
	var r_dy: float = (LANDING_Y + 0.62) - 0.88
	var r_len: float = sqrt(r_dx * r_dx + r_dy * r_dy) + 0.12
	var r_ang: float = rad_to_deg(atan2(r_dy, r_dx))
	_add_box(
		Vector3(r_len, 0.085, 0.11),
		Vector3((1.66 + 5.22) * 0.5, (0.88 + LANDING_Y + 0.62) * 0.5, -2.14),
		ebony_tread,
		Vector3(0.0, 0.0, r_ang)
	)

	BuildingStandards.add_nonwalkable_stair_blocker(self, Vector3(3.46, 0.95, -2.50), Vector3(3.72, 1.90, 0.92))


func _build_dining_area(ebony_solid: Material, ebony_tread: Material, cream_linen: Material, iron_mat: Material) -> void:
	var table_pos := Vector3(-3.25, 0.0, 0.55)
	# Long Ebony Dining Table (1.30 x 0.78 x 3.20 m)
	_add_box(Vector3(1.30, 0.08, 3.20), table_pos + Vector3(0.0, 0.74, 0.0), ebony_tread)
	_add_box(Vector3(1.10, 0.10, 2.94), table_pos + Vector3(0.0, 0.65, 0.0), ebony_solid)
	for lx in [-0.46, 0.46]:
		for lz in [-1.34, 1.34]:
			_add_box(Vector3(0.11, 0.70, 0.11), table_pos + Vector3(lx, 0.35, lz), ebony_solid)
	_add_box(Vector3(0.09, 0.07, 2.66), table_pos + Vector3(0.0, 0.22, 0.0), ebony_solid)
	# Cream linen centerpiece runner breaking up dark ebony/burgundy!
	_add_box(Vector3(0.56, 0.018, 2.74), table_pos + Vector3(0.0, 0.79, 0.0), cream_linen, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.56, 0.14, 0.02), table_pos + Vector3(0.0, 0.72, 1.38), cream_linen, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_collider(Vector3(1.38, 0.90, 3.28), table_pos + Vector3(0.0, 0.45, 0.0))

	# Single hero Feast centerpiece (roast platter, silver goblets, candle) cleanly centered on linen runner & clear of chandelier!
	_add_prop_sprite("prop_manor_table_feast.png", Vector3(-3.25, 0.80, 0.68), 0.68, "bottom", Color(0.96, 0.92, 0.86, 1.0))
	# Complementary brass-and-silver table place accents at north/south ends of linen runner (no duplicate roast platters!)
	var brass_tbl := _mat_solid(Color(0.72, 0.58, 0.30, 1.0), 0.44, 0.62)
	var silver_tbl := _mat_solid(Color(0.72, 0.74, 0.78, 1.0), 0.38, 0.72)
	_add_box(Vector3(0.16, 0.025, 0.16), table_pos + Vector3(0.0, 0.80, -0.82), silver_tbl, Vector3(0.0, 12.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.07, 0.14, 0.07), table_pos + Vector3(0.16, 0.86, -0.78), brass_tbl, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.16, 0.025, 0.16), table_pos + Vector3(-0.04, 0.80, 1.08), silver_tbl, Vector3(0.0, -8.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Tahap 15A anti-slop wear: slightly skewed wax-dripped candle & spilled goblet accent on table south corner + hearth soot scuff
	var wax_drip := _mat_solid(Color(0.80, 0.75, 0.64, 1.0), 0.86)
	var soot_scuff := _mat_solid(Color(0.11, 0.10, 0.11, 1.0), 0.98)
	_add_box(Vector3(0.09, 0.02, 0.09), table_pos + Vector3(0.32, 0.795, 1.24), wax_drip, Vector3(0.0, 18.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.24, 0.028, 0.18), table_pos + Vector3(-0.34, 0.80, 1.26), ebony_solid, Vector3(0.0, -16.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.68, 0.012, 0.34), Vector3(-1.52, 0.148, -3.44), soot_scuff, Vector3(0.0, -7.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.42, 0.010, 0.28), Vector3(1.56, 0.012, -2.18), soot_scuff, Vector3(0.0, 11.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# 5 Asymmetric High-Backed Gothic Dining Chairs (kept near-front yaw so sprites stay crisp!)
	var chair_specs: Array[Dictionary] = [
		{"pos": Vector3(-4.20, 0.0, -0.22), "yaw": 8.0},
		{"pos": Vector3(-4.18, 0.0, 1.18), "yaw": -5.0},
		{"pos": Vector3(-2.26, 0.0, -0.32), "yaw": -8.0},
		{"pos": Vector3(-2.14, 0.0, 1.12), "yaw": 14.0}, # pulled slightly out & skewed (lived-in wear!)
		{"pos": Vector3(-3.25, 0.0, -1.35), "yaw": -4.0}, # north head chair
	]
	for ch in chair_specs:
		var sp := _add_prop_sprite("prop_manor_highback_chair.png", ch["pos"] as Vector3, 0.96, "bottom", Color(1.0, 0.96, 0.94, 1.0))
		sp.rotation_degrees = Vector3(0.0, float(ch["yaw"]), 0.0)

	# Tiered Wrought-Iron & Gold Chandelier shifted forward-south over dining table (100% clear of silver sideboard!)
	var chan_pos := Vector3(-2.72, 2.28, 1.74)
	_add_box(Vector3(0.04, 0.95, 0.04), chan_pos + Vector3(0.0, 0.78, 0.0), iron_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_prop_sprite("prop_manor_chandelier.png", chan_pos, 0.92, "center", Color(0.98, 0.94, 0.86, 1.0))
	var ch_flame := LayeredOrganicFlame.new()
	ch_flame.configure(0.16, 0.20, 0.08, false, null, 0.0)
	ch_flame.position = chan_pos + Vector3(0.0, 0.08, 0.04)
	add_child(ch_flame)


func _build_silver_sideboard(pos: Vector3, ebony_solid: Material, ebony_tread: Material) -> void:
	# 3D ebony credenza + gleaming silver urn, platters & goblets clearly unobstructed by chandelier!
	_add_box(Vector3(1.64, 0.78, 0.56), pos + Vector3(0.0, 0.39, 0.0), ebony_solid)
	_add_box(Vector3(1.72, 0.06, 0.62), pos + Vector3(0.0, 0.79, 0.0), ebony_tread)
	_add_prop_sprite("prop_manor_sideboard_silver.png", pos + Vector3(0.0, 0.0, 0.33), 1.50, "bottom", Color(1.12, 1.10, 1.06, 1.0))
	_add_collider(Vector3(1.70, 1.00, 0.62), pos + Vector3(0.0, 0.50, 0.0))


func _build_portrait_gallery() -> void:
	# 3 DIFFERENT ancestral paintings + 1 woven heraldic wall tapestry (ALL 100% clear of top-left & top-right HUD!)
	# Lord ancestor portrait moved to unobstructed center-north bay right beside fireplace
	_add_prop_sprite("prop_manor_portrait_lord.png", Vector3(0.58, 1.98, -4.02), 1.00, "center", Color(1.06, 1.02, 0.98, 1.0))
	var lady := _add_prop_sprite("prop_manor_portrait_lady.png", Vector3(-5.38, 1.98, -0.15), 0.98, "center", Color(1.04, 1.00, 0.96, 1.0))
	lady.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	# Estate landscape moved cleanly onto West wall south bay (never behind top-left HUD!)
	var estate := _add_prop_sprite("prop_manor_portrait_estate.png", Vector3(-5.38, 1.88, 2.25), 0.94, "center", Color(1.04, 1.00, 0.96, 1.0))
	estate.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	# Heraldic tapestry shifted inward & cleanly below top cornice/HUD so entire frame reads crisp!
	_add_prop_sprite("prop_manor_tapestry_wall.png", Vector3(2.38, 2.08, -4.00), 1.04, "center", Color(1.12, 1.06, 1.00, 1.0))


func _build_front_left_lounge(ebony_solid: Material, ebony_tread: Material, carpet_burg: Material) -> void:
	# Tahap 13D-2: fills previously bare front-left hall quadrant using ONLY existing manor props!
	# Small dark-burgundy lounge rug grounding the front-left corner
	_add_box(Vector3(1.96, 0.016, 1.56), Vector3(-3.98, 0.008, 2.86), carpet_burg, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Ebony occasional side table + dark ledger, brass tray & wax taper (replaces awkward 3rd roast platter on small lounge table!)
	var st_pos := Vector3(-4.52, 0.0, 2.92)
	_add_box(Vector3(0.84, 0.06, 0.68), st_pos + Vector3(0.0, 0.62, 0.0), ebony_tread)
	for lx in [-0.32, 0.32]:
		for lz in [-0.24, 0.24]:
			_add_box(Vector3(0.08, 0.60, 0.08), st_pos + Vector3(lx, 0.30, lz), ebony_solid)
	var st_book := _mat_solid(Color(0.36, 0.14, 0.18, 1.0), 0.88)
	var st_wax := _mat_solid(Color(0.84, 0.78, 0.66, 1.0), 0.84)
	var st_brass := _mat_solid(Color(0.72, 0.58, 0.30, 1.0), 0.44, 0.62)
	_add_box(Vector3(0.28, 0.036, 0.21), st_pos + Vector3(-0.14, 0.67, 0.04), st_book, Vector3(0.0, 14.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.11, 0.024, 0.11), st_pos + Vector3(0.18, 0.662, -0.06), st_brass, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.048, 0.15, 0.048), st_pos + Vector3(0.18, 0.745, -0.06), st_wax, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_collider(Vector3(0.92, 0.80, 0.76), st_pos + Vector3(0.0, 0.40, 0.0))
	# Angled existing burgundy leather wingback armchair facing inward
	var l_arm := _add_prop_sprite("prop_manor_leather_armchair.png", Vector3(-3.36, 0.0, 3.08), 0.98, "bottom", Color(1.06, 1.00, 0.98, 1.0))
	l_arm.flip_h = true
	l_arm.rotation_degrees = Vector3(0.0, 16.0, 0.0)
	_add_collider(Vector3(0.84, 0.90, 0.82), Vector3(-3.36, 0.45, 3.08))
	# Existing standing candelabra illuminating front-left lounge & dining side
	_add_prop_sprite("prop_manor_candelabra_floor.png", Vector3(-4.68, 0.0, 2.02), 1.18, "bottom", Color(0.88, 0.80, 0.68, 1.0))


func _build_study_corner(pos: Vector3, ebony_solid: Material, ebony_tread: Material) -> void:
	# Asymmetric East-Front Study Desk for Lord Valerian (cream letters, wax seal, silver inkwell)
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0.0, -6.0, 0.0)
	add_child(holder)

	_add_box_to(holder, Vector3(1.54, 0.72, 0.70), Vector3(0.0, 0.36, 0.0), ebony_solid)
	_add_box_to(holder, Vector3(1.62, 0.06, 0.76), Vector3(0.0, 0.74, 0.0), ebony_tread)

	var desk_sp := Sprite3D.new()
	var tex := _load_tex(PROP_DIR + "prop_manor_study_desk.png")
	desk_sp.texture = tex
	desk_sp.pixel_size = 1.38 / float(maxi(1, tex.get_height()) if tex != null else 64)
	desk_sp.position = Vector3(0.0, 0.69, 0.38)
	desk_sp.shaded = true
	desk_sp.modulate = Color(1.04, 1.00, 0.96, 1.0)
	desk_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	desk_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	desk_sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(desk_sp)

	_add_collider(Vector3(1.62, 0.86, 0.78), pos + Vector3(0.0, 0.43, 0.0))

	# Tufted burgundy leather wingback armchair skewed naturally
	var arm := _add_prop_sprite("prop_manor_leather_armchair.png", Vector3(4.18, 0.0, 2.68), 0.98, "bottom", Color(1.04, 0.98, 0.98, 1.0))
	arm.rotation_degrees = Vector3(0.0, -18.0, 0.0)


func _build_candelabras() -> void:
	# Asymmetric standing floor candelabras (muted antique gold, zero bright yellow wash)
	_add_prop_sprite("prop_manor_candelabra_floor.png", Vector3(-0.12, 0.0, -3.48), 1.28, "bottom", Color(0.86, 0.78, 0.66, 1.0))
	var cfl := LayeredOrganicFlame.new()
	cfl.configure(0.14, 0.18, 0.07, false, null, 0.0)
	cfl.position = Vector3(-0.12, 1.12, -3.42)
	add_child(cfl)

	_add_prop_sprite("prop_manor_candelabra_floor.png", Vector3(1.40, 0.0, -2.02), 1.24, "bottom", Color(0.84, 0.76, 0.64, 1.0))


func _make_soft_beam_texture() -> ImageTexture:
	var w: int = 32
	var h: int = 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var v: float = float(y) / float(h - 1)
		# Brightest near window top (v=0), gently fades toward floor (v=1)
		var y_fade: float = pow(1.0 - v, 1.35) * smoothstep(0.0, 0.14, v)
		for x in range(w):
			var u: float = (float(x) / float(w - 1)) * 2.0 - 1.0
			var x_fade: float = maxf(0.0, cos(u * PI * 0.5))
			x_fade = x_fade * x_fade
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(x_fade * y_fade, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _add_moonlight_beam(pos: Vector3, sz: Vector2, rot_deg: Vector3, alpha: float) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = sz
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.56, 0.68, 0.96, alpha)
	m.albedo_texture = _make_soft_beam_texture()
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


func _add_gothic_lancet_window(pos: Vector3, yaw_deg: float, sz: Vector2, trim_mat: Material, glass_mat: Material) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	add_child(holder)
	_add_box_to(holder, Vector3(sz.x + 0.24, 0.10, 0.18), Vector3(0.0, 0.0, 0.05), trim_mat)
	for sx in [-1.0, 1.0]:
		_add_box_to(holder, Vector3(0.11, sz.y - 0.28, 0.14), Vector3(sx * (sz.x * 0.5 + 0.05), (sz.y - 0.28) * 0.5, 0.04), trim_mat)
		_add_box_to(holder, Vector3(0.48, 0.11, 0.16), Vector3(sx * 0.18, sz.y - 0.10, 0.05), trim_mat, Vector3(0.0, 0.0, -sx * 44.0))
	_add_box_to(holder, Vector3(sz.x, sz.y - 0.22, 0.04), Vector3(0.0, (sz.y - 0.22) * 0.5 + 0.02, 0.02), glass_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _add_east_bay_alcove(pos: Vector3, trim_mat: Material, ebony_mat: Material, glass_mat: Material) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	add_child(holder)
	_add_box_to(holder, Vector3(1.88, 0.12, 0.26), Vector3(0.0, 0.0, 0.06), trim_mat)
	_add_box_to(holder, Vector3(1.88, 0.14, 0.28), Vector3(0.0, 1.62, 0.06), ebony_mat)
	for mx in [-0.88, -0.28, 0.28, 0.88]:
		_add_box_to(holder, Vector3(0.11, 1.60, 0.18), Vector3(mx, 0.80, 0.05), trim_mat)
	_add_box_to(holder, Vector3(1.68, 1.54, 0.04), Vector3(0.0, 0.80, 0.02), glass_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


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
