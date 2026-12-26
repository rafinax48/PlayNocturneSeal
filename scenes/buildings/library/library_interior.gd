extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const PROP_DIR := "res://assets/buildings/props/"

# Royal Library (library) Tahap 9B — 6 Shell Fixes + Full Furnishings, Props & Aurelia
const ROOM_W := 11.20
const ROOM_D := 8.40
const HALF_W := ROOM_W * 0.5   # 5.60
const HALF_D := ROOM_D * 0.5   # 4.20
const WALL_H := 2.94           # Lowered 0.18m (Tahap 13D-2) so upper north cornice & clerestory stay 100% uncut!
const WAINSCOT_H := 0.88
const MEZZ_Y := 1.96
const MEZZ_FRONT_Z := -2.90

@onready var walk_bounds: Node = $WalkBounds
@onready var camera_config: Node = $CameraConfig

var _tex_cache: Dictionary = {}


func _ready() -> void:
	# Strictly keep player in front of rear mezzanine columns (z >= -2.55)
	walk_bounds.set_meta(&"min_xz", Vector2(-5.00, -2.55))
	walk_bounds.set_meta(&"max_xz", Vector2(5.00, 3.72))

	camera_config.set_meta(&"min_cam", Vector2(-0.35, -0.35))
	camera_config.set_meta(&"max_cam", Vector2(0.35, 0.35))
	camera_config.set_meta(&"camera_offset", Vector3(0.0, 17.6, 37.8))
	camera_config.set_meta(&"look_offset", Vector3(0.0, 2.00, -0.78))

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
	one_to_one: bool = false,
	explicit_uv: Vector2 = Vector2.ZERO,
	dir: String = TEX_DIR
) -> StandardMaterial3D:
	var tex := _load_tex(dir + fname)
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


func _build_interior() -> void:
	# Shell Fix #3 + 13B-B brightness balance: muted limestone & warm ivory calibrated to ~40 luma
	var floor_stone := _mat_surf("floor_library_stone_dark.png", ROOM_W, ROOM_D, Color(0.78, 0.76, 0.78, 1.0), 0.96)
	# Shell Fix #2: Deep desaturated midnight carpet at exact 32 px/m running continuously from exit to rear podium
	var carpet_len: float = 6.15  # z = -2.25..+3.90
	var carpet_mat := _mat_surf("carpet_library_midnight.png", 1.80, carpet_len, Color(0.86, 0.86, 0.90, 1.0), 0.97, false, Vector2(1.0, carpet_len / 2.0))
	var rush_mat := _mat_surf("mat_rush_woven.png", 2.00, 0.72, Color(0.62, 0.58, 0.54, 1.0), 0.98)

	# Shell Fix #4: Warm muted ivory interior walls matching exterior ivory (calibrated for night mood)
	var wall_ivory_n := _mat_surf("stone_library_ivory.png", ROOM_W, WALL_H - WAINSCOT_H, Color(0.64, 0.62, 0.60, 1.0), 0.94)
	var wall_ivory_s := _mat_surf("stone_library_ivory.png", ROOM_D, WALL_H - WAINSCOT_H, Color(0.60, 0.58, 0.57, 1.0), 0.94)
	var pilaster_fluted := _mat_surf("stone_library_fluted.png", 0.90, 2.20, Color(0.67, 0.65, 0.63, 1.0), 0.92)
	var trim_ivory := _mat_surf("stone_library_ivory.png", 2.4, 0.45, Color(0.66, 0.64, 0.62, 1.0), 0.93)
	var recess_stone := _mat_surf("stone_library_ivory.png", 1.8, 1.4, Color(0.48, 0.46, 0.45, 1.0), 0.95)

	var wood_wainscot_n := _mat_surf("wood_dark_beams.png", ROOM_W, WAINSCOT_H, Color(0.62, 0.56, 0.50, 1.0), 0.92)
	var wood_wainscot_s := _mat_surf("wood_dark_beams.png", ROOM_D, WAINSCOT_H, Color(0.56, 0.50, 0.45, 1.0), 0.92)
	var wood_oak := _mat_surf("wood_dark_beams.png", 1.8, 1.2, Color(0.78, 0.69, 0.60, 1.0), 0.90)
	var wood_tread := _mat_surf("wood_floor_warm.png", 1.2, 0.8, Color(0.70, 0.61, 0.51, 1.0), 0.90)
	var wood_deck := _mat_surf("wood_floor_warm.png", ROOM_W - 0.3, 1.35, Color(0.62, 0.54, 0.47, 1.0), 0.93)
	var wall_low_mat := _mat_surf("stone_library_ivory.png", 4.6, 0.44, Color(0.58, 0.56, 0.54, 1.0), 0.94)

	var win_warm := _mat_surf("window_leaded_glass.png", 1.0, 1.0, Color(0.88, 0.76, 0.58, 1.0), 0.30, false, Vector2(1.0, 1.6))
	win_warm.emission_enabled = true
	win_warm.emission = Color(0.95, 0.68, 0.36, 1.0)
	win_warm.emission_energy_multiplier = 0.28

	# ---------------------------------------------------------
	# 1. FLOOR, MIDNIGHT RUNNER (NO gold outline boxes — Shell Fix #1)
	# ---------------------------------------------------------
	_add_box(Vector3(ROOM_W + 0.48, 0.32, ROOM_D + 0.48), Vector3(0.0, -0.26, 0.0), wall_low_mat)
	_add_box(Vector3(ROOM_W, 0.16, ROOM_D), Vector3(0.0, -0.08, 0.0), floor_stone, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Midnight-blue woven runner connects directly from rear lectern (-2.25) to exit mat (+3.90)
	_add_box(Vector3(1.80, 0.018, carpet_len), Vector3(0.0, 0.009, 0.825), carpet_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(2.00, 0.022, 0.72), Vector3(0.0, 0.011, HALF_D - 0.34), rush_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# ---------------------------------------------------------
	# 2. NORTH, WEST & EAST WALLS (Warm Ivory + Clerestory Fix #6)
	# ---------------------------------------------------------
	var upper_h: float = WALL_H - WAINSCOT_H
	var upper_cy: float = WAINSCOT_H + upper_h * 0.5
	# North wall
	_add_box(Vector3(ROOM_W + 0.32, WAINSCOT_H, 0.28), Vector3(0.0, WAINSCOT_H * 0.5, -HALF_D - 0.12), wood_wainscot_n)
	_add_box(Vector3(ROOM_W + 0.32, upper_h, 0.28), Vector3(0.0, upper_cy, -HALF_D - 0.12), wall_ivory_n)
	_add_box(Vector3(ROOM_W + 0.36, 0.10, 0.34), Vector3(0.0, WAINSCOT_H, -HALF_D - 0.06), wood_oak)
	_add_box(Vector3(ROOM_W + 0.42, 0.16, 0.42), Vector3(0.0, WALL_H + 0.04, -HALF_D - 0.04), trim_ivory)

	# West & East walls
	for sx in [-1.0, 1.0]:
		var wx: float = sx * (HALF_W + 0.12)
		_add_box(Vector3(0.28, WAINSCOT_H, ROOM_D + 0.32), Vector3(wx, WAINSCOT_H * 0.5, 0.0), wood_wainscot_s)
		_add_box(Vector3(0.28, upper_h, ROOM_D + 0.32), Vector3(wx, upper_cy, 0.0), wall_ivory_s)
		_add_box(Vector3(0.34, 0.10, ROOM_D + 0.36), Vector3(sx * (HALF_W + 0.06), WAINSCOT_H, 0.0), wood_oak)
		_add_box(Vector3(0.42, 0.16, ROOM_D + 0.42), Vector3(sx * (HALF_W + 0.04), WALL_H + 0.04, 0.0), trim_ivory)

	# Fluted classical pilasters dividing walls into bays
	for px in [-5.32, -2.90, -0.82, 0.82, 2.90, 5.32]:
		_add_box(Vector3(0.28, WALL_H - 0.06, 0.22), Vector3(px, (WALL_H - 0.06) * 0.5, -HALF_D + 0.04), pilaster_fluted)
		_add_box(Vector3(0.36, 0.11, 0.28), Vector3(px, WALL_H - 0.08, -HALF_D + 0.06), trim_ivory)
	for sx in [-1.0, 1.0]:
		for pz in [-2.90, -0.55, 1.65, 3.92]:
			_add_box(Vector3(0.22, WALL_H - 0.06, 0.28), Vector3(sx * (HALF_W - 0.04), (WALL_H - 0.06) * 0.5, pz), pilaster_fluted)
			_add_box(Vector3(0.28, 0.11, 0.36), Vector3(sx * (HALF_W - 0.06), WALL_H - 0.08, pz), trim_ivory)

	# 3 arched clerestory windows on upper north wall (y = 1.98..2.62m, cleanly inside frame below crown cornice!)
	for nx in [-3.45, 0.0, 3.45]:
		_add_recessed_arch_wall_bay(Vector3(nx, 1.98, -HALF_D + 0.02), 0.0, Vector2(0.76, 0.62), trim_ivory, recess_stone, win_warm)

	# 2 recessed tall arched leaded windows on West & East walls (between shelves / framing light)
	for sx in [-1.0, 1.0]:
		var yaw: float = 90.0 if sx < 0.0 else -90.0
		for wz in [-1.65, 1.65]:
			_add_recessed_arch_wall_bay(Vector3(sx * (HALF_W - 0.01), 1.12, wz), yaw, Vector2(0.78, 1.48), trim_ivory, recess_stone, win_warm)

	# ---------------------------------------------------------
	# 3. DECORATIVE REAR 2ND-FLOOR MEZZANINE + STAIRCASE WITH BALUSTRADE (Fix #5)
	# ---------------------------------------------------------
	_build_rear_mezzanine(wood_deck, wood_oak, wood_tread, pilaster_fluted, trim_ivory)

	# ---------------------------------------------------------
	# 4. LOW SOUTH CUTAWAY WALL (0.44 m) + OPEN 2.00 m EXIT DOORWAY
	# ---------------------------------------------------------
	var seg_w: float = HALF_W - 1.00
	for sx in [-1.0, 1.0]:
		var seg_cx: float = sx * (1.00 + seg_w * 0.5)
		_add_box(Vector3(seg_w, 0.44, 0.26), Vector3(seg_cx, 0.22, HALF_D + 0.04), wall_low_mat)
		_add_box(Vector3(seg_w + 0.06, 0.08, 0.34), Vector3(seg_cx, 0.46, HALF_D + 0.04), wood_oak)
		_add_box(Vector3(0.28, 0.62, 0.36), Vector3(sx * 1.14, 0.31, HALF_D + 0.04), trim_ivory)
		_add_box(Vector3(0.36, 0.08, 0.42), Vector3(sx * 1.14, 0.64, HALF_D + 0.04), trim_ivory)

	# ---------------------------------------------------------
	# 5. TAHAP 9B: 12 VARIED TOWERING BOOKSHELVES + ROYAL ARCHIVE PLAQUE
	# ---------------------------------------------------------
	_build_all_bookshelves(wood_oak)
	_add_prop_sprite("sign_library_open_book.png", Vector3(0.0, 1.18, -4.02), 0.88, "center", false, Color(1.0, 0.98, 0.94, 1.0))

	# ---------------------------------------------------------
	# 6. CENTRAL LONG READING TABLE + 3 GREEN BANKER LAMPS + 4 ASKEW CHAIRS
	# ---------------------------------------------------------
	_build_reading_table(wood_oak, wood_tread)

	# ---------------------------------------------------------
	# 7. REAR PODIUM / LECTERN (meets carpet north edge at z = -2.25)
	# ---------------------------------------------------------
	_add_prop_sprite("prop_library_lectern.png", Vector3(0.0, 0.0, -2.05), 1.24, "bottom", false, Color(0.98, 0.95, 0.90, 1.0))
	_add_collider(Vector3(0.68, 1.15, 0.50), Vector3(0.0, 0.575, -2.05))
	_add_prop_sprite("prop_library_book_stacks.png", Vector3(0.82, 0.0, -2.10), 0.58, "bottom", false, Color(0.94, 0.92, 0.88, 1.0))

	# ---------------------------------------------------------
	# 8. FRONT-HALF ASYMMETRIC FURNITURE (NO mirror symmetry!)
	# ---------------------------------------------------------
	# Left-Front: Multi-drawer Index Catalog Cabinet + stacked books
	_build_catalog_cabinet(Vector3(-3.75, 0.0, 2.25), 5.0, wood_oak, wood_tread)
	_add_prop_sprite("prop_library_book_stacks.png", Vector3(-3.98, 1.01, 2.22), 0.44, "bottom", false, Color(0.96, 0.94, 0.90, 1.0))
	_add_prop_sprite("prop_library_book_stacks.png", Vector3(-4.72, 0.0, 1.42), 0.62, "bottom", false, Color(0.92, 0.90, 0.86, 1.0))

	# Right-Front: Low 2-tier Short Bookshelf + small standing lectern + leaning rolling ladder
	_build_short_bookshelf(Vector3(3.68, 0.0, 2.22), -4.0, wood_oak, wood_tread)
	_add_prop_sprite("prop_library_lectern.png", Vector3(2.38, 0.0, 2.68), 1.04, "bottom", false, Color(0.96, 0.94, 0.90, 1.0))
	_add_collider(Vector3(0.56, 1.00, 0.46), Vector3(2.38, 0.50, 2.68))
	var front_ladder := _add_prop_sprite("prop_library_rolling_ladder.png", Vector3(4.68, 0.0, 2.05), 1.38, "bottom", false, Color(0.96, 0.92, 0.88, 1.0))
	front_ladder.rotation_degrees = Vector3(0.0, -14.0, 8.0)

	# ---------------------------------------------------------
	# 9. MID-ROOM ARCHIVE ACCENTS (Grounded Globe w/ 3D Pedestal + Contact Shadow, Ladders, Scroll Rack)
	# ---------------------------------------------------------
	var globe_pos := Vector3(-3.85, 0.0, -1.65)
	# Grounded 3D dark-oak circular plinth foot + soft dark contact shadow disc so globe NEVER looks floating!
	var g_plinth := MeshInstance3D.new()
	var g_cyl := CylinderMesh.new()
	g_cyl.top_radius = 0.25
	g_cyl.bottom_radius = 0.30
	g_cyl.height = 0.075
	g_cyl.radial_segments = 12
	g_plinth.mesh = g_cyl
	g_plinth.material_override = wood_oak
	g_plinth.position = globe_pos + Vector3(0.0, 0.0375, 0.0)
	add_child(g_plinth)
	var g_sh_tex := _load_tex("res://assets/textures/hd2d/soft_glow.png")
	if g_sh_tex != null:
		var g_sh_mat := StandardMaterial3D.new()
		g_sh_mat.albedo_texture = g_sh_tex
		g_sh_mat.albedo_color = Color(0.01, 0.01, 0.02, 0.74)
		g_sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		g_sh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		g_sh_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		g_sh_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var g_sh_mi := MeshInstance3D.new()
		var g_sh_q := QuadMesh.new()
		g_sh_q.size = Vector2(0.92, 0.76)
		g_sh_mi.mesh = g_sh_q
		g_sh_mi.material_override = g_sh_mat
		g_sh_mi.position = globe_pos + Vector3(0.0, 0.014, 0.02)
		g_sh_mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		g_sh_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(g_sh_mi)
	_add_prop_sprite("prop_library_globe.png", globe_pos + Vector3(0.0, 0.02, 0.0), 1.22, "bottom", false, Color(0.98, 0.96, 0.92, 1.0))
	_add_collider(Vector3(0.72, 1.10, 0.72), globe_pos + Vector3(0.0, 0.55, 0.0))

	# West shelf rolling ladder + upper mezzanine rolling ladder
	var west_ladder := _add_prop_sprite("prop_library_rolling_ladder.png", Vector3(-4.82, 0.0, -1.85), 2.15, "bottom", false, Color(0.96, 0.92, 0.88, 1.0))
	west_ladder.rotation_degrees = Vector3(0.0, 76.0, -8.0)
	var mezz_ladder := _add_prop_sprite("prop_library_rolling_ladder.png", Vector3(-2.62, MEZZ_Y, -3.65), 1.05, "bottom", false, Color(0.92, 0.90, 0.86, 1.0))
	mezz_ladder.rotation_degrees = Vector3(-8.0, 0.0, 4.0)

	# East mid-room parchment scroll rack
	_add_prop_sprite("prop_library_scroll_rack.png", Vector3(4.45, 0.0, -0.35), 1.48, "bottom", false, Color(0.98, 0.95, 0.90, 1.0))
	_add_collider(Vector3(0.92, 1.35, 0.58), Vector3(4.45, 0.675, -0.35))

	# ---------------------------------------------------------
	# 10. STRICT 3 SHADOWLESS OMNILIGHT3Ds (toned down for balanced night-archive luminance)
	# ---------------------------------------------------------
	add_child(BuildingStandards.configure_shadowless_omni(Vector3(0.0, 2.30, -2.20), Color(0.96, 0.90, 0.78, 1.0), 0.92, 9.4, 1.20))
	add_child(BuildingStandards.configure_shadowless_omni(Vector3(0.0, 2.40, 0.15), Color(0.96, 0.90, 0.78, 1.0), 1.18, 10.8, 1.18))
	add_child(BuildingStandards.configure_shadowless_omni(Vector3(0.0, 2.30, 2.40), Color(0.94, 0.90, 0.80, 1.0), 0.95, 9.2, 1.20))


func _build_rear_mezzanine(wood_deck: Material, wood_oak: Material, wood_tread: Material, col_mat: Material, trim_mat: Material) -> void:
	var mezz_w: float = 10.80
	var mezz_d: float = 1.30  # z = -4.20..-2.90
	var mezz_cz: float = -HALF_D + mezz_d * 0.5
	_add_box(Vector3(mezz_w, 0.15, mezz_d), Vector3(0.0, MEZZ_Y - 0.075, mezz_cz), wood_deck)
	_add_box(Vector3(mezz_w + 0.08, 0.17, 0.22), Vector3(0.0, MEZZ_Y - 0.085, MEZZ_FRONT_Z - 0.04), wood_oak)

	# 4 classical support columns along front face
	for cx in [-4.85, -1.75, 1.75, 4.85]:
		_add_box(Vector3(0.32, 0.14, 0.32), Vector3(cx, 0.07, -2.96), trim_mat)
		_add_box(Vector3(0.24, MEZZ_Y - 0.28, 0.24), Vector3(cx, 0.14 + (MEZZ_Y - 0.28) * 0.5, -2.96), col_mat)
		_add_box(Vector3(0.34, 0.11, 0.34), Vector3(cx, MEZZ_Y - 0.19, -2.96), trim_mat)

	# Classical balustrade along z = -2.92, leaving stair opening at x = +3.80..+4.92
	var rail_spans: Array[Vector2] = [Vector2(-5.36, 3.80), Vector2(4.92, 5.36)]
	for span in rail_spans:
		var x0: float = span.x
		var x1: float = span.y
		var sw: float = x1 - x0
		var scx: float = (x0 + x1) * 0.5
		_add_box(Vector3(sw, 0.07, 0.12), Vector3(scx, MEZZ_Y + 0.035, -2.92), wood_oak)
		_add_box(Vector3(sw + 0.06, 0.08, 0.15), Vector3(scx, MEZZ_Y + 0.56, -2.92), wood_oak)
		var count: int = maxi(2, int(floor(sw / 0.34)))
		for bi in range(count + 1):
			var bx: float = lerpf(x0 + 0.08, x1 - 0.08, float(bi) / float(count))
			var is_newel: bool = (bi == 0 or bi == count or absf(bx + 1.75) < 0.22 or absf(bx - 1.75) < 0.22)
			var bw: float = 0.13 if is_newel else 0.06
			var bh: float = 0.60 if is_newel else 0.46
			_add_box(Vector3(bw, bh, bw), Vector3(bx, MEZZ_Y + 0.07 + bh * 0.5, -2.92), trim_mat if is_newel else wood_oak)

	# Shell Fix #5: Unmistakable solid NE staircase with risers, oak tread caps, newels, handrail & balusters
	var step_n: int = 8
	for si in range(step_n):
		var t: float = float(si + 1) / float(step_n)
		var sx: float = lerpf(3.86, 4.86, t)
		var sy: float = MEZZ_Y * t
		var riser_h: float = sy
		# Solid dark-oak stepped carriage riser down to floor
		_add_box(Vector3(0.16, riser_h, 0.86), Vector3(sx, riser_h * 0.5, -2.42), wood_oak)
		# Lighter oak tread cap with slight overhang nosing
		_add_box(Vector3(0.22, 0.055, 0.92), Vector3(sx - 0.015, sy - 0.02, -2.42), wood_tread)
		# Turned vertical baluster connecting tread up to sloped handrail
		var bal_h: float = 0.64
		_add_box(Vector3(0.055, bal_h, 0.055), Vector3(sx - 0.04, sy + bal_h * 0.5, -1.96), wood_oak)

	# Bottom & top newel posts + sloped south handrail + side stringer
	_add_box(Vector3(0.14, 0.92, 0.14), Vector3(3.78, 0.46, -1.96), trim_mat)
	_add_box(Vector3(0.14, 0.72, 0.14), Vector3(4.92, MEZZ_Y + 0.36, -1.96), trim_mat)
	var rail_dx: float = 4.92 - 3.78
	var rail_dy: float = (MEZZ_Y + 0.64) - 0.86
	var rail_len: float = sqrt(rail_dx * rail_dx + rail_dy * rail_dy) + 0.10
	var rail_ang: float = rad_to_deg(atan2(rail_dy, rail_dx))
	_add_box(
		Vector3(rail_len, 0.085, 0.11),
		Vector3((3.78 + 4.92) * 0.5, (0.86 + MEZZ_Y + 0.64) * 0.5, -1.96),
		wood_tread,
		Vector3(0.0, 0.0, rail_ang)
	)

	# Strictly block players from climbing the decorative mezzanine stairs at ground level
	BuildingStandards.add_nonwalkable_stair_blocker(self, Vector3(4.36, 0.90, -2.40), Vector3(1.24, 1.80, 1.04))


func _build_all_bookshelves(wood_oak: Material) -> void:
	# 4 Rear Lower Shelves (varied widths, heights & book fill variants)
	_add_bookshelf_unit(Vector3(-4.05, 0.0, -3.96), Vector3(1.72, 1.82, 0.44), 0.0, "prop_library_bookshelf_var1.png", wood_oak)
	_add_bookshelf_unit(Vector3(-1.78, 0.0, -3.96), Vector3(1.56, 1.76, 0.44), 0.0, "prop_library_bookshelf_var2.png", wood_oak)
	_add_bookshelf_unit(Vector3(1.78, 0.0, -3.96), Vector3(1.62, 1.84, 0.44), 0.0, "prop_library_bookshelf_var3.png", wood_oak)
	_add_bookshelf_unit(Vector3(4.05, 0.0, -3.96), Vector3(1.68, 1.74, 0.44), 0.0, "prop_library_bookshelf_var4.png", wood_oak)

	# 4 Rear Mezzanine Upper Shelves (clear of clerestory windows at x = -3.45, 0.0, +3.45!)
	_add_bookshelf_unit(Vector3(-4.60, MEZZ_Y, -3.96), Vector3(1.12, 0.96, 0.42), 0.0, "prop_library_bookshelf_var3.png", wood_oak, false)
	_add_bookshelf_unit(Vector3(-2.02, MEZZ_Y, -3.96), Vector3(1.62, 0.92, 0.42), 0.0, "prop_library_bookshelf_var4.png", wood_oak, false)
	_add_bookshelf_unit(Vector3(2.02, MEZZ_Y, -3.96), Vector3(1.62, 0.98, 0.42), 0.0, "prop_library_bookshelf_var1.png", wood_oak, false)
	_add_bookshelf_unit(Vector3(4.60, MEZZ_Y, -3.96), Vector3(1.08, 0.90, 0.42), 0.0, "prop_library_bookshelf_var2.png", wood_oak, false)

	# 2 West Side Tall Shelves
	_add_bookshelf_unit(Vector3(-5.28, 0.0, -1.95), Vector3(1.72, 2.48, 0.44), 90.0, "prop_library_bookshelf_var2.png", wood_oak)
	_add_bookshelf_unit(Vector3(-5.28, 0.0, -0.10), Vector3(1.62, 2.34, 0.44), 90.0, "prop_library_bookshelf_var4.png", wood_oak)

	# 2 East Side Tall Shelves (staggered vs west & clear of NE stair!)
	_add_bookshelf_unit(Vector3(5.28, 0.0, -1.10), Vector3(1.48, 2.42, 0.44), -90.0, "prop_library_bookshelf_var1.png", wood_oak)
	_add_bookshelf_unit(Vector3(5.28, 0.0, 0.52), Vector3(1.38, 2.26, 0.44), -90.0, "prop_library_bookshelf_var3.png", wood_oak)


func _add_bookshelf_unit(pos: Vector3, size: Vector3, yaw_deg: float, fill_png: String, frame_mat: Material, add_col: bool = true) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	add_child(holder)

	# 3D dark-oak carcase + stepped crown cap
	_add_box_to(holder, size, Vector3(0.0, size.y * 0.5, 0.0), frame_mat)
	_add_box_to(holder, Vector3(size.x + 0.08, 0.07, size.z + 0.07), Vector3(0.0, size.y + 0.035, 0.015), frame_mat)

	# Crisp pixel-art book-fill face texture mounted slightly proud of front face
	var face_mat := _mat_surf(fill_png, size.x, size.y, Color(0.96, 0.94, 0.92, 1.0), 0.92, true, Vector2.ONE, PROP_DIR)
	var q := QuadMesh.new()
	q.size = Vector2(size.x - 0.08, size.y - 0.08)
	var qmi := MeshInstance3D.new()
	qmi.mesh = q
	qmi.material_override = face_mat
	qmi.position = Vector3(0.0, size.y * 0.5, size.z * 0.5 + 0.008)
	qmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(qmi)

	if add_col:
		var col_sz := Vector3(size.x, size.y, size.z) if absf(yaw_deg) < 45.0 else Vector3(size.z, size.y, size.x)
		_add_collider(col_sz, pos + Vector3(0.0, size.y * 0.5, 0.0))


func _build_reading_table(wood_oak: Material, wood_top: Material) -> void:
	var table_pos := Vector3(0.0, 0.0, 0.15)
	# Solid dark-oak tabletop + apron + 4 turned legs + central stretcher
	_add_box(Vector3(4.10, 0.08, 1.12), table_pos + Vector3(0.0, 0.74, 0.0), wood_top)
	_add_box(Vector3(3.86, 0.10, 0.92), table_pos + Vector3(0.0, 0.65, 0.0), wood_oak)
	for lx in [-1.76, 1.76]:
		for lz in [-0.38, 0.38]:
			_add_box(Vector3(0.11, 0.70, 0.11), table_pos + Vector3(lx, 0.35, lz), wood_oak)
	_add_box(Vector3(3.56, 0.07, 0.09), table_pos + Vector3(0.0, 0.22, 0.0), wood_oak)
	_add_collider(Vector3(4.16, 0.90, 1.18), table_pos + Vector3(0.0, 0.45, 0.0))

	# 3 Emerald Green Banker Reading Lamps atop table (Tahap 15A: subtle asymmetric offset on right lamp!)
	for l_spec in [Vector3(-1.35, 0.79, 0.12), Vector3(0.04, 0.79, 0.10), Vector3(1.30, 0.79, 0.18)]:
		_add_prop_sprite("prop_library_green_lamp.png", l_spec, 0.52, "bottom", false, Color(1.06, 1.08, 1.04, 1.0))
	# Asymmetric open/stacked books + Tahap 15A tilted 3D folio, unrolled scroll & melted brass wax candle (0 extra OmniLight!)
	_add_prop_sprite("prop_library_book_stacks.png", Vector3(0.68, 0.79, 0.36), 0.36, "bottom", false, Color(0.98, 0.96, 0.92, 1.0))
	_add_prop_sprite("prop_library_book_stacks.png", Vector3(-0.76, 0.79, -0.10), 0.32, "bottom", false, Color(0.96, 0.94, 0.90, 1.0))
	var leather_burg := _mat_solid(Color(0.36, 0.15, 0.16, 1.0), 0.90)
	var page_cream := _mat_solid(Color(0.76, 0.70, 0.58, 1.0), 0.92)
	var wax_mat := _mat_solid(Color(0.84, 0.78, 0.64, 1.0), 0.82)
	var wick_glow := _mat_solid(Color(1.0, 0.80, 0.38, 1.0), 0.4, 0.0, 0.95, Color(1.0, 0.72, 0.28, 1.0))
	var brass_sm := _mat_solid(Color(0.58, 0.46, 0.24, 1.0), 0.48, 0.52)
	# Askew open tome on west-front reading table corner
	_add_box(Vector3(0.30, 0.032, 0.22), table_pos + Vector3(-1.72, 0.80, 0.24), leather_burg, Vector3(0.0, 19.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.26, 0.022, 0.19), table_pos + Vector3(-1.72, 0.822, 0.24), page_cream, Vector3(0.0, 19.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Partially unrolled parchment scroll + brass wax candle on east-north reading table corner
	_add_box(Vector3(0.28, 0.018, 0.16), table_pos + Vector3(0.76, 0.792, -0.24), page_cream, Vector3(0.0, -14.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.11, 0.025, 0.11), table_pos + Vector3(1.74, 0.795, -0.18), brass_sm, Vector3(0.0, 12.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.048, 0.13, 0.048), table_pos + Vector3(1.74, 0.87, -0.18), wax_mat, Vector3(0.0, 12.0, 3.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.032, 0.055, 0.032), table_pos + Vector3(1.74, 0.96, -0.18), wick_glow, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Crooked open ledger resting on top of left-front catalog cabinet (x = -3.32, z = 2.24)
	_add_box(Vector3(0.28, 0.035, 0.21), Vector3(-3.32, 1.05, 2.24), leather_burg, Vector3(0.0, -21.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.24, 0.022, 0.18), Vector3(-3.32, 1.072, 2.24), page_cream, Vector3(0.0, -21.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Subtle boot-scuff wear patch on bottom tread approach of NE mezzanine stair
	var scuff_dark := _mat_solid(Color(0.16, 0.14, 0.13, 1.0), 0.98)
	_add_box(Vector3(0.46, 0.010, 0.42), Vector3(3.52, 0.012, -2.38), scuff_dark, Vector3(0.0, 8.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# 4 Askew Reading Chairs (2 north, 2 south)
	var chair_specs: Array[Dictionary] = [
		{"pos": Vector3(-1.12, 0.0, -0.68), "yaw": -8.0},
		{"pos": Vector3(1.18, 0.0, -0.64), "yaw": 6.0},
		{"pos": Vector3(-1.05, 0.0, 0.98), "yaw": 12.0},
		{"pos": Vector3(1.22, 0.0, 1.04), "yaw": -5.0},
	]
	for ch in chair_specs:
		var sp := _add_prop_sprite("prop_library_chair.png", ch["pos"] as Vector3, 0.88, "bottom", false, Color(0.96, 0.94, 0.90, 1.0))
		sp.rotation_degrees = Vector3(0.0, float(ch["yaw"]), 0.0)


func _build_catalog_cabinet(pos: Vector3, yaw_deg: float, wood_oak: Material, wood_top: Material) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	add_child(holder)

	var sz := Vector3(1.58, 1.00, 0.62)
	_add_box_to(holder, sz, Vector3(0.0, sz.y * 0.5, 0.0), wood_oak)
	_add_box_to(holder, Vector3(sz.x + 0.08, 0.06, sz.z + 0.08), Vector3(0.0, sz.y + 0.01, 0.0), wood_top)

	var face_mat := _mat_surf("prop_library_catalog_front.png", sz.x, sz.y, Color(1.0, 0.98, 0.94, 1.0), 0.90, true, Vector2.ONE, PROP_DIR)
	var q := QuadMesh.new()
	q.size = Vector2(sz.x - 0.06, sz.y - 0.06)
	var qmi := MeshInstance3D.new()
	qmi.mesh = q
	qmi.material_override = face_mat
	qmi.position = Vector3(0.0, sz.y * 0.5, sz.z * 0.5 + 0.01)
	qmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(qmi)

	_add_collider(Vector3(1.64, 1.05, 0.68), pos + Vector3(0.0, 0.525, 0.0))


func _build_short_bookshelf(pos: Vector3, yaw_deg: float, wood_oak: Material, wood_top: Material) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	add_child(holder)

	var sz := Vector3(1.68, 0.94, 0.56)
	_add_box_to(holder, sz, Vector3(0.0, sz.y * 0.5, 0.0), wood_oak)
	_add_box_to(holder, Vector3(sz.x + 0.08, 0.06, sz.z + 0.08), Vector3(0.0, sz.y + 0.01, 0.0), wood_top)

	var face_mat := _mat_surf("prop_library_short_shelf.png", sz.x, sz.y, Color(1.0, 0.98, 0.94, 1.0), 0.92, true, Vector2.ONE, PROP_DIR)
	var q := QuadMesh.new()
	q.size = Vector2(sz.x - 0.06, sz.y - 0.06)
	var qmi := MeshInstance3D.new()
	qmi.mesh = q
	qmi.material_override = face_mat
	qmi.position = Vector3(0.0, sz.y * 0.5, sz.z * 0.5 + 0.01)
	qmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(qmi)

	_add_collider(Vector3(1.74, 1.00, 0.62), pos + Vector3(0.0, 0.50, 0.0))


func _add_prop_sprite(
	fname: String,
	pos: Vector3,
	height_m: float,
	anchor: String = "bottom",
	billboard: bool = false,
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
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y if billboard else BaseMaterial3D.BILLBOARD_DISABLED
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sp)
	return sp


func _add_recessed_arch_wall_bay(
	base_pos: Vector3,
	yaw_deg: float,
	inner_size: Vector2,
	trim_mat: Material,
	recess_mat: Material,
	glass_mat: Material
) -> void:
	var holder := Node3D.new()
	holder.position = base_pos
	holder.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	add_child(holder)

	var w: float = inner_size.x
	var h: float = inner_size.y
	var r: float = w * 0.5
	var rect_h: float = maxf(0.18, h - r)

	_add_box_to(holder, Vector3(w + 0.22, 0.09, 0.18), Vector3(0.0, 0.0, 0.05), trim_mat)
	for sx in [-1.0, 1.0]:
		_add_box_to(holder, Vector3(0.10, rect_h + 0.06, 0.14), Vector3(sx * (r + 0.05), rect_h * 0.5, 0.04), trim_mat)

	var pane_mat: Material = glass_mat if glass_mat != null else recess_mat
	_add_box_to(holder, Vector3(w, rect_h, 0.04), Vector3(0.0, rect_h * 0.5 + 0.02, 0.02), pane_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	var disc := CylinderMesh.new()
	disc.top_radius = r
	disc.bottom_radius = r
	disc.height = 0.04
	disc.radial_segments = 10
	disc.rings = 1
	var dm := MeshInstance3D.new()
	dm.mesh = disc
	dm.material_override = pane_mat
	dm.position = Vector3(0.0, rect_h + 0.02, 0.02)
	dm.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	dm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(dm)

	for k in range(-2, 3):
		var ang: float = float(k) * 0.42
		var ax: float = sin(ang) * (r + 0.05)
		var ay: float = rect_h + cos(ang) * (r + 0.04)
		_add_box_to(holder, Vector3(0.17, 0.10, 0.15), Vector3(ax, ay, 0.05), trim_mat, Vector3(0.0, 0.0, -rad_to_deg(ang)))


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


func _add_box(
	size: Vector3,
	pos: Vector3,
	mat: Material,
	rot_deg: Vector3 = Vector3.ZERO,
	shadow_mode: GeometryInstance3D.ShadowCastingSetting = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
) -> MeshInstance3D:
	return _add_box_to(self, size, pos, mat, rot_deg, shadow_mode)


func _add_box_to(
	parent: Node3D,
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
	parent.add_child(mi)
	return mi
