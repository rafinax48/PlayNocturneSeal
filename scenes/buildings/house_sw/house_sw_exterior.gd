extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const PROP_DIR := "res://assets/buildings/props/"
const SIGN_PATH := "res://assets/buildings/props/sign_atelier.png"

# Exact house_sw lot: 5.4m wide (-2.70..+2.70) x 3.6m deep (0.0..-3.60), height <= 4.5m
const LOT_W := 5.40
const LOT_D := 3.60

var _tex_cache: Dictionary = {}
var _lantern_flame: MeshInstance3D = null
var _time_accum: float = 0.0


func _ready() -> void:
	# Explicit label sits cleanly on upper gable slope clear of door, windows & atelier sign
	set_meta(&"door_label_y", 3.18)
	set_meta(&"door_label_z", -0.35)
	_build_exterior()


func _process(delta: float) -> void:
	_time_accum += delta
	if _lantern_flame != null:
		var s: float = 1.0 + 0.08 * sin(_time_accum * 7.2) + 0.04 * cos(_time_accum * 12.6)
		_lantern_flame.scale = Vector3(s, s * 1.1, s)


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
	m.metallic_specular = 0.25 if metallic == 0.0 else 0.55
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission_col
		m.emission_energy_multiplier = emission_energy
	return m


func _build_exterior() -> void:
	# All world surfaces strictly follow 32 px/m via BuildingStandards (uv1_scale = 1 on SurfaceTool custom UV meshes!)
	var wall_planks := _mat_tex("wood_siding_vertical.png", 2.96, 1.92, Color(0.96, 0.94, 0.92, 1.0), 0.90)
	var wall_planks_1x1 := _mat_tex("wood_siding_vertical.png", 2.0, 2.0, Color(0.96, 0.94, 0.92, 1.0), 0.90, Color.BLACK, 0.0, true)
	var stone_base := _mat_tex("stone_foundation_dark.png", 3.1, 0.36, Color(0.86, 0.88, 0.94, 1.0), 0.92)
	# Tahap 13D-1: boosted terracotta clay roof contrast for night legibility (preserving terracotta hue!)
	var roof_clay_1x1 := _mat_tex("roof_clay_terracotta.png", 2.0, 2.0, Color(1.48, 1.42, 1.38, 1.0), 0.76, Color(0.46, 0.17, 0.14, 1.0), 0.13, true)
	var wood_dark := _mat_tex("wood_dark_beams.png", 1.2, 1.8, Color(0.88, 0.84, 0.80, 1.0), 0.86)
	var wood_warm := _mat_tex("wood_floor_warm.png", 1.6, 1.4, Color(0.88, 0.82, 0.76, 1.0), 0.84)
	var porch_earth := _mat_tex("stone_foundation_dark.png", 2.4, 3.3, Color(0.68, 0.64, 0.62, 1.0), 0.96)
	porch_earth.metallic_specular = 0.0

	var win_warm := _mat_tex("window_leaded_glass.png", 1.0, 1.0, Color(0.94, 0.78, 0.54, 1.0), 0.25, Color(0.95, 0.58, 0.20, 1.0), 0.45, true)
	var iron_mat := _mat_solid(Color(0.14, 0.15, 0.19, 1.0), 0.46, 0.68)
	var lantern_glow := _mat_solid(Color(0.96, 0.64, 0.22, 1.0), 0.24, 0.0, 0.92, Color(1.0, 0.58, 0.18, 1.0))

	# ---------------------------------------------------------
	# 1. LEFT ENCLOSED WORKSHOP BODY (x = -2.70 .. +0.26, width = 2.96m, depth = 3.40m)
	#    Vertical wood planks ONLY (NO cross-braced plaster, NO glasshouse)
	# ---------------------------------------------------------
	var w_x0: float = -2.70
	var w_x1: float = 0.26
	var w_w: float = w_x1 - w_x0
	var w_cx: float = (w_x0 + w_x1) * 0.5  # -1.22 (matches DoorAnchor!)
	var w_d: float = 3.40
	var w_cz: float = -w_d * 0.5
	var wall_h: float = 1.92

	_add_box(Vector3(w_w, wall_h, w_d), Vector3(w_cx, wall_h * 0.5, w_cz), wall_planks)
	_add_box(Vector3(w_w + 0.12, 0.30, w_d + 0.12), Vector3(w_cx, 0.15, w_cz), stone_base)

	# Structural corner & mid-wall dark oak timber posts + horizontal tie beam
	for px in [w_x0 + 0.04, w_x1 - 0.04]:
		_add_box(Vector3(0.14, wall_h, 0.14), Vector3(px, wall_h * 0.5, 0.01), wood_dark)
		_add_box(Vector3(0.14, wall_h, 0.14), Vector3(px, wall_h * 0.5, -w_d + 0.02), wood_dark)
	_add_box(Vector3(w_w + 0.14, 0.14, 0.14), Vector3(w_cx, wall_h, 0.02), wood_dark)

	# Front & Rear Asymmetric Gable Wall Polygons (peaks cleanly at x = -1.22, y = 3.66; drops to (-2.70, 1.92) & (+0.26, 2.62))
	var pk_x: float = -1.22
	var pk_y: float = 3.66
	var sh_x: float = w_x1
	var sh_y: float = 2.64
	_build_gable_wall_face(0.0, Vector2(w_x0, wall_h), Vector2(sh_x, wall_h), Vector2(sh_x, sh_y), Vector2(pk_x, pk_y), true, wall_planks_1x1)
	_build_gable_wall_face(-w_d, Vector2(w_x0, wall_h), Vector2(sh_x, wall_h), Vector2(sh_x, sh_y), Vector2(pk_x, pk_y), false, wall_planks_1x1)

	# Dark oak vertical post extension under front shoulder cleanly below roof beam (zero protrusion above ridge)
	_add_box(Vector3(0.14, sh_y - wall_h, 0.14), Vector3(sh_x - 0.04, (wall_h + sh_y) * 0.5, 0.01), wood_dark)
	_add_box(Vector3(0.14, pk_y - wall_h - 0.36, 0.10), Vector3(pk_x, wall_h + (pk_y - wall_h - 0.36) * 0.5, 0.01), wood_dark)

	# Entrance Doorway aligned to DoorAnchor (x = -1.22) — high-contrast lighter ash frame & honey-cedar door leaf
	var dx: float = -1.22
	var door_frame_mat := _mat_tex("wood_floor_warm.png", 1.2, 1.6, Color(1.06, 0.96, 0.82, 1.0), 0.86)
	var door_leaf_mat := _mat_tex("wood_floor_warm.png", 0.9, 1.5, Color(1.22, 0.98, 0.74, 1.0), 0.82)
	var brass_handle := _mat_solid(Color(0.84, 0.68, 0.34, 1.0), 0.38, 0.56)
	_add_box(Vector3(1.12, 0.08, 0.28), Vector3(dx, 0.04, 0.12), stone_base)
	_add_box(Vector3(0.14, 1.52, 0.18), Vector3(dx - 0.45, 0.76, 0.04), door_frame_mat)
	_add_box(Vector3(0.14, 1.52, 0.18), Vector3(dx + 0.45, 0.76, 0.04), door_frame_mat)
	_add_box(Vector3(1.06, 0.15, 0.20), Vector3(dx, 1.55, 0.05), door_frame_mat)
	_add_box(Vector3(0.78, 1.46, 0.07), Vector3(dx, 0.77, 0.02), door_leaf_mat)
	# Small warm glazed upper craft peep-pane + bold iron strap hinges + brass latch
	_add_box(Vector3(0.32, 0.28, 0.03), Vector3(dx, 1.18, 0.06), win_warm, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.36, 0.04, 0.04), Vector3(dx, 1.18, 0.07), iron_mat)
	_add_box(Vector3(0.04, 0.30, 0.04), Vector3(dx, 1.18, 0.07), iron_mat)
	_add_box(Vector3(0.58, 0.055, 0.035), Vector3(dx - 0.06, 0.42, 0.065), iron_mat)
	_add_box(Vector3(0.58, 0.055, 0.035), Vector3(dx - 0.06, 0.94, 0.065), iron_mat)
	_add_box(Vector3(0.08, 0.13, 0.05), Vector3(dx + 0.26, 0.76, 0.07), brass_handle)

	# Two Recessed Diamond-Mullioned Glowing Windows flanking door
	_build_recessed_window(Vector3(-2.14, 0.96, 0.01), Vector2(0.50, 0.56), wood_dark, iron_mat, win_warm)
	_build_recessed_window(Vector3(-0.30, 0.96, 0.01), Vector2(0.50, 0.56), wood_dark, iron_mat, win_warm)

	# ---------------------------------------------------------
	# 2. LONG ASYMMETRIC RED-BROWN CLAY TILE GABLE ROOF (32 px/m oriented down-slope!)
	# ---------------------------------------------------------
	var rz_front: float = 0.22
	var rz_back: float = -3.62
	var left_eave := Vector2(-2.88, 1.72)
	var ridge := Vector2(pk_x, pk_y + 0.04)
	var shoulder := Vector2(sh_x, sh_y + 0.04)
	var right_eave := Vector2(2.86, 1.80)

	# Left steep slope, Right upper workshop slope, Right extended porch cat-slide slope
	_build_roof_slope(ridge, left_eave, rz_front, rz_back, true, roof_clay_1x1, wood_dark)
	_build_roof_slope(ridge, shoulder, rz_front, rz_back, false, roof_clay_1x1, wood_dark)
	_build_roof_slope(shoulder, right_eave, rz_front, rz_back, false, roof_clay_1x1, wood_dark)

	# Clay ridge cap beam & terracotta crest
	_add_box(Vector3(0.22, 0.16, rz_front - rz_back + 0.06), Vector3(ridge.x, ridge.y + 0.02, (rz_front + rz_back) * 0.5), roof_clay_1x1)
	_add_box(Vector3(0.16, 0.06, rz_front - rz_back + 0.08), Vector3(ridge.x, ridge.y + 0.09, (rz_front + rz_back) * 0.5), wood_dark)

	# Front overhanging bargeboard beams tracing exact asymmetric silhouette
	_add_slope_beam(ridge, left_eave, rz_front - 0.04, 0.12, wood_dark)
	_add_slope_beam(ridge, shoulder, rz_front - 0.04, 0.12, wood_dark)
	_add_slope_beam(shoulder, right_eave, rz_front - 0.04, 0.12, wood_dark)

	# ---------------------------------------------------------
	# 3. RIGHT OPEN WORK PORCH (Teras Kerja Terbuka: x = +0.26 .. +2.70, z = 0.0 .. -3.40)
	#    Decorative ONLY -> covered by full lot physics collider!
	# ---------------------------------------------------------
	var p_x0: float = 0.26
	var p_x1: float = 2.68
	var p_w: float = p_x1 - p_x0
	var p_cx: float = (p_x0 + p_x1) * 0.5
	var p_eave_h: float = 1.84

	# Compact porch timber & earth-stone floor platform (low step, zero clipping)
	_add_box(Vector3(p_w, 0.08, w_d), Vector3(p_cx, 0.04, w_cz), porch_earth, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Stout timber corner posts + front porch header beam + corner knee braces + low back/east wooden rails
	_add_box(Vector3(0.15, p_eave_h, 0.15), Vector3(p_x1 - 0.06, p_eave_h * 0.5, -0.06), wood_dark)
	_add_box(Vector3(0.15, p_eave_h, 0.15), Vector3(p_x1 - 0.06, p_eave_h * 0.5, -w_d + 0.10), wood_dark)
	_add_box(Vector3(p_w + 0.14, 0.14, 0.14), Vector3(p_cx, p_eave_h, -0.06), wood_dark)
	_add_box(Vector3(0.12, 0.12, w_d), Vector3(p_x1 - 0.06, p_eave_h, w_cz), wood_dark)

	# Low wooden porch rails along back & east edge (keeps front view 100% open!)
	_add_box(Vector3(p_w, 0.10, 0.09), Vector3(p_cx, 0.72, -w_d + 0.14), wood_dark)
	_add_box(Vector3(0.09, 0.10, w_d - 0.2), Vector3(p_x1 - 0.06, 0.72, w_cz), wood_dark)
	for bi in range(4):
		var bz: float = -0.75 - float(bi) * 0.72
		_add_box(Vector3(0.07, 0.68, 0.07), Vector3(p_x1 - 0.06, 0.36, bz), wood_dark)

	# Front Corner Knee Braces on Porch Header
	_add_box(Vector3(0.42, 0.09, 0.09), Vector3(p_x0 + 0.18, p_eave_h - 0.18, -0.06), wood_dark, Vector3(0.0, 0.0, 42.0))
	_add_box(Vector3(0.42, 0.09, 0.09), Vector3(p_x1 - 0.22, p_eave_h - 0.18, -0.06), wood_dark, Vector3(0.0, 0.0, -42.0))

	# Hanging "ATELIER" Wood Signboard & Hanging Iron Amber Lantern under Front Porch Beam
	_add_prop_sprite(SIGN_PATH, Vector3(p_x0 + 0.72, 1.76, -0.02), 0.50, "top", false, Color(0.98, 0.96, 0.94, 1.0))
	_build_hanging_lantern(Vector3(p_x1 - 0.52, p_eave_h - 0.04, -0.14), iron_mat, lantern_glow)
	# Soft warm porch pool + low-range local fill light so workbench & clay pots under porch read clearly at night
	var porch_fill := BuildingStandards.configure_shadowless_omni(Vector3(p_cx + 0.25, 1.32, -0.78), Color(1.0, 0.74, 0.36, 1.0), 1.15, 3.8, 1.35)
	add_child(porch_fill)

	# Hand Saw hanging on central timber post (left porch edge)
	_add_prop_sprite(PROP_DIR + "prop_craft_handsaw.png", Vector3(p_x0 + 0.06, 1.38, 0.08), 0.62, "top", false, Color(0.94, 0.92, 0.90, 1.0))

	# Folded purple cloth bolts stool on front-left porch floor
	_add_prop_sprite(PROP_DIR + "prop_craft_porch_cloth_stool.png", Vector3(p_x0 + 0.52, 0.08, -0.42), 0.66, "bottom", true, Color(0.92, 0.90, 0.94, 1.0))

	# Outdoor Carpenter Workbench on Right Side of Porch + Craft Woodworking Tools on top
	var wb_pos := Vector3(p_cx + 0.36, 0.08, -1.12)
	_add_box(Vector3(1.18, 0.08, 0.62), wb_pos + Vector3(0.0, 0.64, 0.0), wood_warm)
	for lx in [-0.46, 0.46]:
		for lz in [-0.22, 0.22]:
			_add_box(Vector3(0.09, 0.62, 0.09), wb_pos + Vector3(lx, 0.31, lz), wood_dark)
	_add_box(Vector3(0.96, 0.06, 0.08), wb_pos + Vector3(0.0, 0.22, 0.0), wood_dark)
	_add_prop_sprite(PROP_DIR + "prop_craft_wood_tools.png", wb_pos + Vector3(0.0, 0.68, 0.02), 0.42, "bottom", true, Color(0.95, 0.94, 0.92, 1.0))

	# Rear Porch Pottery Shelf + Drying Clay Jars + Sawn Lumber Stack
	var sh_pos := Vector3(p_cx - 0.15, 0.08, -2.55)
	_add_box(Vector3(1.26, 0.06, 0.40), sh_pos + Vector3(0.0, 0.54, 0.0), wood_warm)
	_add_box(Vector3(1.26, 0.06, 0.40), sh_pos + Vector3(0.0, 1.02, 0.0), wood_warm)
	_add_box(Vector3(0.08, 1.04, 0.36), sh_pos + Vector3(-0.56, 0.52, 0.0), wood_dark)
	_add_box(Vector3(0.08, 1.04, 0.36), sh_pos + Vector3(0.56, 0.52, 0.0), wood_dark)
	_add_prop_sprite(PROP_DIR + "prop_craft_jars_group.png", sh_pos + Vector3(-0.18, 0.57, 0.04), 0.38, "bottom", false, Color(0.95, 0.93, 0.91, 1.0))
	_add_prop_sprite(PROP_DIR + "prop_craft_jars_tall.png", sh_pos + Vector3(0.24, 1.05, 0.04), 0.44, "bottom", false, Color(0.95, 0.93, 0.91, 1.0))

	# Ground Clay Jar beside bench & Barrel of Cut Dowels near right porch front edge
	_add_prop_sprite(PROP_DIR + "prop_craft_jars_tall.png", Vector3(p_x1 - 0.34, 0.08, -0.45), 0.54, "bottom", true, Color(0.94, 0.92, 0.90, 1.0))
	_add_prop_sprite(PROP_DIR + "prop_craft_lumber_barrel.png", Vector3(-2.55, 0.0, -0.55), 0.72, "bottom", true, Color(0.92, 0.90, 0.88, 1.0))
	# Tahap 15A anti-slop wear: wood shavings under outdoor workbench (reuses wood_warm!) + moss patch on left plinth
	var moss_base := _mat_solid(Color(0.16, 0.24, 0.14, 1.0), 0.96)
	for sv in [wb_pos + Vector3(-0.34, 0.012, 0.40), wb_pos + Vector3(0.12, 0.012, 0.44), wb_pos + Vector3(0.42, 0.012, 0.32)]:
		_add_box(Vector3(0.10, 0.014, 0.055), sv, wood_warm, Vector3(0.0, sv.x * 65.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.36, 0.14, 0.05), Vector3(-2.22, 0.18, 0.03), moss_base, Vector3(0.0, 0.0, 4.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# ---------------------------------------------------------
	# 4. FULL-LOT COLLIDER (Covers enclosed workshop AND decorative open porch -> Requirement 2!)
	# ---------------------------------------------------------
	var body := StaticBody3D.new()
	body.name = "RumahKerajinanExteriorCollider"
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(LOT_W, 3.8, LOT_D)
	cs.shape = shape
	cs.position = Vector3(0.0, 1.9, -LOT_D * 0.5)
	body.add_child(cs)
	add_child(body)


func _build_gable_wall_face(
	z_pos: float,
	bl: Vector2,
	br: Vector2,
	shoulder: Vector2,
	peak: Vector2,
	front_facing: bool,
	mat: Material
) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector2] = [bl, br, shoulder, peak]
	var tris: Array[Vector3i] = [
		Vector3i(0, 1, 2),
		Vector3i(0, 2, 3),
	]
	if not front_facing:
		tris = [
			Vector3i(0, 2, 1),
			Vector3i(0, 3, 2),
		]
	var norm := Vector3(0.0, 0.0, 1.0 if front_facing else -1.0)
	for tri in tris:
		for idx in [tri.x, tri.y, tri.z]:
			var p2: Vector2 = pts[idx]
			st.set_normal(norm)
			st.set_uv(Vector2(p2.x / 2.0, -p2.y / 2.0))
			st.add_vertex(Vector3(p2.x, p2.y, z_pos))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)


func _build_roof_slope(
	high_pt: Vector2,
	low_pt: Vector2,
	z_front: float,
	z_back: float,
	slope_left: bool,
	roof_mat: Material,
	underside_mat: Material
) -> void:
	var slope_vec: Vector2 = low_pt - high_pt
	var slope_len: float = slope_vec.length()
	var z_len: float = z_front - z_back

	# Outward top surface normal (CW perpendicular pointing upward)
	var n2: Vector2
	if slope_left:
		n2 = Vector2(slope_vec.y, -slope_vec.x).normalized()  # slope_x < 0, slope_y < 0 -> (-, +) up-left!
	else:
		n2 = Vector2(-slope_vec.y, slope_vec.x).normalized()  # slope_x > 0, slope_y < 0 -> (+, +) up-right!
	var n3 := Vector3(n2.x, n2.y, 0.0)
	var thick: float = 0.13

	# Build crisp 32 px/m top surface where V runs DOWN the slope (from ridge high_pt -> eave low_pt)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p_hf := Vector3(high_pt.x, high_pt.y, z_front)
	var p_hb := Vector3(high_pt.x, high_pt.y, z_back)
	var p_lf := Vector3(low_pt.x, low_pt.y, z_front)
	var p_lb := Vector3(low_pt.x, low_pt.y, z_back)

	var verts: Array[Vector3] = [p_hf, p_hb, p_lb, p_lf]
	var uvs: Array[Vector2] = [
		Vector2(0.0, 0.0),
		Vector2(z_len / 2.0, 0.0),
		Vector2(z_len / 2.0, slope_len / 2.0),
		Vector2(0.0, slope_len / 2.0),
	]
	# Ensure triangle cross product agrees with n3 (+Y upward component)
	var t1 := (verts[1] - verts[0]).cross(verts[2] - verts[0])
	var order: Array[int] = [0, 1, 2, 0, 2, 3]
	if t1.dot(n3) < 0.0:
		order = [0, 2, 1, 0, 3, 2]
	for idx in order:
		st.set_normal(n3)
		st.set_uv(uvs[idx])
		st.add_vertex(verts[idx])
	var top_mi := MeshInstance3D.new()
	top_mi.mesh = st.commit()
	top_mi.material_override = roof_mat
	top_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(top_mi)

	# Structural dark timber sheathing slab directly underneath roof surface so soffits/edges are solid from all angles
	var mid_2d := (high_pt + low_pt) * 0.5 - n2 * (thick * 0.52)
	var mid_z := (z_front + z_back) * 0.5
	var angle_rad: float = atan2(slope_vec.y, slope_vec.x) if not slope_left else atan2(-slope_vec.y, -slope_vec.x)
	_add_box(
		Vector3(slope_len, thick, z_len - 0.02),
		Vector3(mid_2d.x, mid_2d.y, mid_z),
		underside_mat,
		Vector3(0.0, 0.0, rad_to_deg(angle_rad))
	)


func _add_slope_beam(p0: Vector2, p1: Vector2, z_pos: float, thickness: float, mat: Material) -> void:
	var d := p1 - p0
	var mid := (p0 + p1) * 0.5
	var ang := atan2(d.y, d.x)
	_add_box(Vector3(d.length() + 0.06, thickness, thickness), Vector3(mid.x, mid.y - 0.05, z_pos), mat, Vector3(0.0, 0.0, rad_to_deg(ang)))


func _build_recessed_window(pos: Vector3, sz: Vector2, frame_mat: Material, iron_mat: Material, win_mat: Material) -> void:
	_add_box(Vector3(sz.x, sz.y, 0.03), pos + Vector3(0.0, 0.0, 0.01), win_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.08, sz.y + 0.10, 0.12), pos + Vector3(-sz.x * 0.5 - 0.03, 0.0, 0.04), frame_mat)
	_add_box(Vector3(0.08, sz.y + 0.10, 0.12), pos + Vector3(sz.x * 0.5 + 0.03, 0.0, 0.04), frame_mat)
	_add_box(Vector3(sz.x + 0.16, 0.08, 0.14), pos + Vector3(0.0, sz.y * 0.5 + 0.03, 0.05), frame_mat)
	_add_box(Vector3(sz.x + 0.20, 0.09, 0.16), pos + Vector3(0.0, -sz.y * 0.5 - 0.04, 0.06), frame_mat)
	_add_box(Vector3(0.035, sz.y, 0.04), pos + Vector3(0.0, 0.0, 0.03), iron_mat)
	_add_box(Vector3(sz.x, 0.035, 0.04), pos + Vector3(0.0, 0.0, 0.03), iron_mat)


func _build_hanging_lantern(hook_pos: Vector3, iron_mat: Material, glow_mat: Material) -> void:
	_add_cylinder(0.018, 0.22, hook_pos - Vector3(0.0, 0.11, 0.0), iron_mat)
	var body_pos := hook_pos - Vector3(0.0, 0.30, 0.0)
	_add_box(Vector3(0.22, 0.05, 0.22), body_pos + Vector3(0.0, 0.12, 0.0), iron_mat)
	_add_box(Vector3(0.14, 0.04, 0.14), body_pos + Vector3(0.0, 0.16, 0.0), iron_mat)
	_lantern_flame = _add_cylinder(0.065, 0.17, body_pos, glow_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.18, 0.04, 0.18), body_pos - Vector3(0.0, 0.10, 0.0), iron_mat)


func _add_prop_sprite(path: String, pos: Vector3, height_m: float, anchor_mode: String = "bottom", billboard_y: bool = false, tint: Color = Color.WHITE) -> Sprite3D:
	var tex := _load_tex(path)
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


func _add_box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = cast_mode
	add_child(mi)
	return mi


func _add_cylinder(radius: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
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
