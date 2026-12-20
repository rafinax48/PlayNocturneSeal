extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"

# Royal Library (library) Phase A — Architectural SHELL ONLY (NO bookshelves/table/props yet!)
# Props, short front-half catalog shelves, and custom Aurelia sprite are added in Phase B.
const ROOM_W := 11.20
const ROOM_D := 8.40
const HALF_W := ROOM_W * 0.5   # 5.60
const HALF_D := ROOM_D * 0.5   # 4.20
const WALL_H := 3.45
const WAINSCOT_H := 0.98
const MEZZ_Y := 2.18
const MEZZ_FRONT_Z := -2.85

@onready var walk_bounds: Node = $WalkBounds
@onready var camera_config: Node = $CameraConfig

var _tex_cache: Dictionary = {}


func _ready() -> void:
	# Strictly keep player in front of rear mezzanine columns (z >= -2.55)
	walk_bounds.set_meta(&"min_xz", Vector2(-5.05, -2.55))
	walk_bounds.set_meta(&"max_xz", Vector2(5.05, 3.72))

	camera_config.set_meta(&"min_cam", Vector2(-0.35, -0.35))
	camera_config.set_meta(&"max_cam", Vector2(0.35, 0.35))
	camera_config.set_meta(&"camera_offset", Vector3(0.0, 18.2, 38.6))
	camera_config.set_meta(&"look_offset", Vector3(0.0, 2.55, -0.95))

	_build_interior_shell()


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


func _build_interior_shell() -> void:
	# Night-safe non-emissive interior materials (metallic_specular = 0.0, zero blowout)
	var floor_stone := _mat_surf("floor_library_stone_dark.png", ROOM_W, ROOM_D, Color(0.84, 0.82, 0.82, 1.0), 0.96)
	var carpet_mat := _mat_surf("carpet_library_midnight.png", 1.80, 6.50, Color(0.88, 0.88, 0.92, 1.0), 0.96, false, Vector2(1.0, 3.25))
	var rush_mat := _mat_surf("mat_rush_woven.png", 2.00, 0.72, Color(0.72, 0.68, 0.62, 1.0), 0.98)

	var wall_ivory_n := _mat_surf("stone_library_ivory.png", ROOM_W, WALL_H - WAINSCOT_H, Color(0.60, 0.57, 0.53, 1.0), 0.95)
	var wall_ivory_s := _mat_surf("stone_library_ivory.png", ROOM_D, WALL_H - WAINSCOT_H, Color(0.56, 0.54, 0.50, 1.0), 0.95)
	var pilaster_fluted := _mat_surf("stone_library_fluted.png", 0.90, 2.40, Color(0.74, 0.71, 0.66, 1.0), 0.92)
	var trim_ivory := _mat_surf("stone_library_ivory.png", 2.4, 0.45, Color(0.72, 0.69, 0.64, 1.0), 0.93)
	var recess_stone := _mat_surf("stone_library_ivory.png", 1.8, 1.4, Color(0.46, 0.44, 0.41, 1.0), 0.96)

	var wood_wainscot_n := _mat_surf("wood_dark_beams.png", ROOM_W, WAINSCOT_H, Color(0.68, 0.62, 0.56, 1.0), 0.92)
	var wood_wainscot_s := _mat_surf("wood_dark_beams.png", ROOM_D, WAINSCOT_H, Color(0.62, 0.56, 0.50, 1.0), 0.92)
	var wood_oak := _mat_surf("wood_dark_beams.png", 1.8, 1.2, Color(0.76, 0.68, 0.60, 1.0), 0.90)
	var wood_deck := _mat_surf("wood_floor_warm.png", ROOM_W - 0.3, 1.45, Color(0.66, 0.58, 0.50, 1.0), 0.93)
	var wall_low_mat := _mat_surf("stone_library_ivory.png", 4.6, 0.44, Color(0.60, 0.58, 0.54, 1.0), 0.94)

	var win_warm := _mat_surf("window_leaded_glass.png", 1.0, 1.0, Color(0.84, 0.72, 0.54, 1.0), 0.30, true)
	win_warm.emission_enabled = true
	win_warm.emission = Color(0.92, 0.62, 0.28, 1.0)
	win_warm.emission_energy_multiplier = 0.28

	# ---------------------------------------------------------
	# 1. FLOOR, MIDNIGHT RUNNER, EXIT MAT & PHASE B FRONT-ZONE OUTLINES
	# ---------------------------------------------------------
	_add_box(Vector3(ROOM_W + 0.48, 0.32, ROOM_D + 0.48), Vector3(0.0, -0.26, 0.0), wall_low_mat)
	_add_box(Vector3(ROOM_W, 0.16, ROOM_D), Vector3(0.0, -0.08, 0.0), floor_stone, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Central midnight-blue woven archive runner (1.80m x 6.50m)
	_add_box(Vector3(1.80, 0.018, 6.50), Vector3(0.0, 0.009, 0.50), carpet_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Woven rush mat at exit opening
	_add_box(Vector3(2.00, 0.022, 0.72), Vector3(0.0, 0.011, HALF_D - 0.34), rush_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Subtle flush stone floor-trim borders outlining the two future Phase B front-half low-shelf/catalog zones (x = +/-3.6, z = +2.1)
	for sx in [-1.0, 1.0]:
		var zx: float = sx * 3.60
		var zz: float = 2.10
		var zw: float = 2.20
		var zd: float = 1.25
		_add_box(Vector3(zw, 0.012, 0.06), Vector3(zx, 0.006, zz - zd * 0.5), recess_stone, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(Vector3(zw, 0.012, 0.06), Vector3(zx, 0.006, zz + zd * 0.5), recess_stone, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(Vector3(0.06, 0.012, zd), Vector3(zx - zw * 0.5, 0.006, zz), recess_stone, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(Vector3(0.06, 0.012, zd), Vector3(zx + zw * 0.5, 0.006, zz), recess_stone, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# ---------------------------------------------------------
	# 2. NORTH, WEST & EAST WALLS WITH WAINSCOT, PILASTERS & CORNICE
	# ---------------------------------------------------------
	var upper_h: float = WALL_H - WAINSCOT_H
	var upper_cy: float = WAINSCOT_H + upper_h * 0.5
	# North wall
	_add_box(Vector3(ROOM_W + 0.32, WAINSCOT_H, 0.28), Vector3(0.0, WAINSCOT_H * 0.5, -HALF_D - 0.12), wood_wainscot_n)
	_add_box(Vector3(ROOM_W + 0.32, upper_h, 0.28), Vector3(0.0, upper_cy, -HALF_D - 0.12), wall_ivory_n)
	_add_box(Vector3(ROOM_W + 0.36, 0.10, 0.34), Vector3(0.0, WAINSCOT_H, -HALF_D - 0.06), wood_oak)
	_add_box(Vector3(ROOM_W + 0.42, 0.18, 0.42), Vector3(0.0, WALL_H + 0.05, -HALF_D - 0.04), trim_ivory)

	# West & East walls
	for sx in [-1.0, 1.0]:
		var wx: float = sx * (HALF_W + 0.12)
		_add_box(Vector3(0.28, WAINSCOT_H, ROOM_D + 0.32), Vector3(wx, WAINSCOT_H * 0.5, 0.0), wood_wainscot_s)
		_add_box(Vector3(0.28, upper_h, ROOM_D + 0.32), Vector3(wx, upper_cy, 0.0), wall_ivory_s)
		_add_box(Vector3(0.34, 0.10, ROOM_D + 0.36), Vector3(sx * (HALF_W + 0.06), WAINSCOT_H, 0.0), wood_oak)
		_add_box(Vector3(0.42, 0.18, ROOM_D + 0.42), Vector3(sx * (HALF_W + 0.04), WALL_H + 0.05, 0.0), trim_ivory)

	# Fluted classical pilasters dividing north wall into 4 archive bays
	for px in [-5.32, -2.88, -0.78, 0.78, 2.88, 5.32]:
		_add_box(Vector3(0.28, WALL_H - 0.08, 0.22), Vector3(px, (WALL_H - 0.08) * 0.5, -HALF_D + 0.04), pilaster_fluted)
		_add_box(Vector3(0.36, 0.12, 0.28), Vector3(px, WALL_H - 0.10, -HALF_D + 0.06), trim_ivory)
	# Side wall pilasters (west & east)
	for sx in [-1.0, 1.0]:
		for pz in [-2.85, -0.45, 1.75, 3.92]:
			_add_box(Vector3(0.22, WALL_H - 0.08, 0.28), Vector3(sx * (HALF_W - 0.04), (WALL_H - 0.08) * 0.5, pz), pilaster_fluted)
			_add_box(Vector3(0.28, 0.12, 0.36), Vector3(sx * (HALF_W - 0.06), WALL_H - 0.10, pz), trim_ivory)

	# 3 recessed clerestory arched blind niches/windows on upper north mezzanine wall
	for nx in [-3.95, 0.0, 3.95]:
		_add_recessed_arch_wall_bay(Vector3(nx, 2.38, -HALF_D + 0.02), 0.0, Vector2(0.86, 0.72), trim_ivory, recess_stone, win_warm if nx == 0.0 else null)

	# 2 recessed tall arched leaded windows on West wall & 2 on East wall
	for sx in [-1.0, 1.0]:
		var yaw: float = 90.0 if sx < 0.0 else -90.0
		for wz in [-1.65, 0.65]:
			_add_recessed_arch_wall_bay(Vector3(sx * (HALF_W - 0.01), 1.18, wz), yaw, Vector2(0.84, 1.56), trim_ivory, recess_stone, win_warm)

	# ---------------------------------------------------------
	# 3. DECORATIVE REAR 2ND-FLOOR MEZZANINE (z = -4.20..-2.85, y = 2.18 m)
	# ---------------------------------------------------------
	_build_rear_mezzanine(wood_deck, wood_oak, pilaster_fluted, trim_ivory)

	# ---------------------------------------------------------
	# 4. LOW SOUTH CUTAWAY WALL (0.44 m) + OPEN 2.00 m EXIT DOORWAY
	# ---------------------------------------------------------
	var seg_w: float = HALF_W - 1.00  # 4.60m each wing
	for sx in [-1.0, 1.0]:
		var seg_cx: float = sx * (1.00 + seg_w * 0.5)
		_add_box(Vector3(seg_w, 0.44, 0.26), Vector3(seg_cx, 0.22, HALF_D + 0.04), wall_low_mat)
		_add_box(Vector3(seg_w + 0.06, 0.08, 0.34), Vector3(seg_cx, 0.46, HALF_D + 0.04), wood_oak)
		# Short classical jamb piers flanking open exit doorway
		_add_box(Vector3(0.28, 0.64, 0.36), Vector3(sx * 1.14, 0.32, HALF_D + 0.04), trim_ivory)
		_add_box(Vector3(0.36, 0.08, 0.42), Vector3(sx * 1.14, 0.66, HALF_D + 0.04), trim_ivory)

	# ---------------------------------------------------------
	# 5. STRICT 3 SHADOWLESS OMNILIGHT3Ds (L1 rear, L2 center, L3 front)
	# ---------------------------------------------------------
	add_child(BuildingStandards.configure_shadowless_omni(Vector3(0.0, 2.55, -2.15), Color(1.0, 0.84, 0.58, 1.0), 0.95, 9.0, 1.25))
	add_child(BuildingStandards.configure_shadowless_omni(Vector3(0.0, 2.85, 0.15), Color(1.0, 0.86, 0.62, 1.0), 1.40, 10.5, 1.20))
	add_child(BuildingStandards.configure_shadowless_omni(Vector3(0.0, 2.60, 2.55), Color(0.92, 0.86, 0.72, 1.0), 1.05, 8.8, 1.22))


func _build_rear_mezzanine(wood_deck: Material, wood_oak: Material, col_mat: Material, trim_mat: Material) -> void:
	var mezz_w: float = 10.80
	var mezz_d: float = 1.35  # z = -4.20..-2.85
	var mezz_cz: float = -HALF_D + mezz_d * 0.5  # -3.525
	# Dark oak plank deck
	_add_box(Vector3(mezz_w, 0.16, mezz_d), Vector3(0.0, MEZZ_Y - 0.08, mezz_cz), wood_deck)
	# Heavy dark oak front fascia beam
	_add_box(Vector3(mezz_w + 0.08, 0.18, 0.22), Vector3(0.0, MEZZ_Y - 0.09, MEZZ_FRONT_Z - 0.04), wood_oak)

	# 4 classical support columns + corbel brackets along front face (z = -2.92)
	for cx in [-4.85, -1.75, 1.75, 4.85]:
		_add_box(Vector3(0.32, 0.14, 0.32), Vector3(cx, 0.07, -2.92), trim_mat)
		_add_box(Vector3(0.24, MEZZ_Y - 0.30, 0.24), Vector3(cx, 0.14 + (MEZZ_Y - 0.30) * 0.5, -2.92), col_mat)
		_add_box(Vector3(0.34, 0.12, 0.34), Vector3(cx, MEZZ_Y - 0.20, -2.92), trim_mat)
		_add_box(Vector3(0.20, 0.24, 0.24), Vector3(cx, MEZZ_Y - 0.26, -2.92), wood_oak)

	# Classical balustrade along z = -2.88 (y = 2.18..2.84 m), leaving stair opening at x = +3.85..+4.85
	var rail_spans: Array[Vector2] = [Vector2(-5.36, 3.80), Vector2(4.92, 5.36)]
	for span in rail_spans:
		var x0: float = span.x
		var x1: float = span.y
		var sw: float = x1 - x0
		var scx: float = (x0 + x1) * 0.5
		_add_box(Vector3(sw, 0.08, 0.12), Vector3(scx, MEZZ_Y + 0.04, -2.88), wood_oak)
		_add_box(Vector3(sw + 0.06, 0.09, 0.16), Vector3(scx, MEZZ_Y + 0.62, -2.88), wood_oak)
		var count: int = maxi(2, int(floor(sw / 0.34)))
		for bi in range(count + 1):
			var bx: float = lerpf(x0 + 0.08, x1 - 0.08, float(bi) / float(count))
			var is_newel: bool = (bi == 0 or bi == count or absf(bx + 1.75) < 0.22 or absf(bx - 1.75) < 0.22)
			var bw: float = 0.14 if is_newel else 0.065
			var bh: float = 0.66 if is_newel else 0.52
			_add_box(Vector3(bw, bh, bw), Vector3(bx, MEZZ_Y + 0.08 + bh * 0.5, -2.88), trim_mat if is_newel else wood_oak)

	# Decorative non-walkable NE staircase (x = +3.80..+4.92, z = -2.85..-1.95)
	var step_n: int = 8
	for si in range(step_n):
		var t: float = float(si + 1) / float(step_n)
		var sx: float = lerpf(3.88, 4.86, t)
		var sy: float = MEZZ_Y * t
		_add_box(Vector3(0.20, 0.07, 0.88), Vector3(sx, sy - 0.035, -2.40), wood_oak)
	# Side stringers, grounded rear support post & handrail framing stair
	_add_box(Vector3(2.38, 0.16, 0.08), Vector3(4.36, MEZZ_Y * 0.5 - 0.10, -1.96), wood_oak, Vector3(0.0, 0.0, 62.0))
	_add_box(Vector3(2.38, 0.07, 0.08), Vector3(4.36, MEZZ_Y * 0.5 + 0.56, -1.96), wood_oak, Vector3(0.0, 0.0, 62.0))
	_add_box(Vector3(0.14, 0.72, 0.14), Vector3(3.82, 0.36, -1.96), wood_oak)
	_add_box(Vector3(0.16, 1.98, 0.16), Vector3(4.84, 0.99, -2.40), wood_oak)

	# Strictly block players from climbing the decorative mezzanine stairs at ground level
	BuildingStandards.add_nonwalkable_stair_blocker(self, Vector3(4.36, 0.90, -2.40), Vector3(1.24, 1.80, 1.04))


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
	var rect_h: float = maxf(0.20, h - r)

	_add_box_to(holder, Vector3(w + 0.24, 0.09, 0.18), Vector3(0.0, 0.0, 0.05), trim_mat)
	for sx in [-1.0, 1.0]:
		_add_box_to(holder, Vector3(0.11, rect_h + 0.06, 0.14), Vector3(sx * (r + 0.05), rect_h * 0.5, 0.04), trim_mat)

	var pane_mat: Material = glass_mat if glass_mat != null else recess_mat
	_add_box_to(holder, Vector3(w, rect_h, 0.04), Vector3(0.0, rect_h * 0.5 + 0.02, 0.02), pane_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	var disc := CylinderMesh.new()
	disc.top_radius = r
	disc.bottom_radius = r
	disc.height = 0.04
	disc.radial_segments = 12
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
		_add_box_to(holder, Vector3(0.18, 0.10, 0.15), Vector3(ax, ay, 0.05), trim_mat, Vector3(0.0, 0.0, -rad_to_deg(ang)))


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
