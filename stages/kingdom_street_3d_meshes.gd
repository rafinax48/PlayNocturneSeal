extends RefCounted
class_name KingdomStreet3DMeshes

# Procedural HD-2D 3D Street Prop Mesh, Super-Atlas & Per-Lot Cell Merger (Tahap 16B-FIX + 16C-1)
# - Zero Blender dependency: pure SurfaceTool / ArrayMesh with 32 px/m UV (1 tile = 2.0 m)
# - TEXTURE_FILTER_NEAREST on all materials
# - Super-Atlas 256x256 (4x4 slots of 64x64) merges lamps, lanterns, benches, tables/stools, and fountain stonework
#   into <= 10 compact Per-Lot Cell MeshInstance3Ds (AABB <= 12 m) -> slashes draw calls & preserves <= 6 static / <= 7 walk OmniLights
# - Pilot 3 trees locked to Opsi 1 (-15% canopy brightness, albedo_color = 0.83/0.83/0.81, bark luma 29.3 preserved)
# - Deterministic RNG (seed = 16042026)

const STREET_TEX_DIR := "res://assets/textures/hd2d/street_3d/"
const SHADER_DIR := "res://assets/shaders/"
const PIXELS_PER_METER := 32.0
const TILE_METERS := 2.0 # 64px tile / 32 px/m = 2.0 m per UV repeat
const TREE_SEED := 16042026

# Super-Atlas 256x256 (4x4 slots of 64x64)
const SLOT_IRON := 0
const SLOT_BRASS := 1
const SLOT_OAK := 2
const SLOT_STONE := 3
const SLOT_BARK := 4
const SLOT_WET_STONE := 5
const SLOT_FOUNTAIN_RELIEF := 6
const SLOT_STALL_CANOPY := 7
const SLOT_CRATE_STENCIL := 8
const SLOT_CLOTH_RUNNER := 9
const SLOT_DARK_OAK := 10
const SLOT_IRON_DARK := 11


static func load_street_tex(filename: String) -> Texture2D:
	var path: String = STREET_TEX_DIR + filename
	var tex := load(path) as Texture2D
	if tex != null and tex.get_width() >= 16:
		return tex
	var abs_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return tex


static func build_materials() -> Dictionary:
	var mats: Dictionary = {}

	# Single Super-Atlas opaque material for ALL 3D street props per lot cell (1 draw call per cell!)
	var super_atlas := StandardMaterial3D.new()
	super_atlas.albedo_texture = load_street_tex("street_props_atlas_256.png")
	super_atlas.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	super_atlas.albedo_color = Color(0.98, 0.98, 0.99, 1.0)
	super_atlas.metallic = 0.14
	super_atlas.roughness = 0.78
	mats["super_atlas"] = super_atlas

	# Emissive lantern glass material (cast_shadow = OFF)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.98, 0.72, 0.28, 1.0)
	glass.emission_enabled = true
	glass.emission = Color(1.0, 0.62, 0.18, 1.0)
	glass.emission_energy_multiplier = 1.05
	glass.roughness = 0.28
	mats["glass"] = glass

	# Tree bark material (warm textured dark oak brown, luma ~29.3 preserved)
	var bark := StandardMaterial3D.new()
	bark.albedo_texture = load_street_tex("street_tree_bark.png")
	bark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	bark.albedo_color = Color(1.05, 0.89, 0.76, 1.0)
	bark.roughness = 0.88
	bark.disable_receive_shadows = true
	mats["bark"] = bark

	# Single 128x128 2x2 Foliage Atlas packing all 3 Nano Banana foliage clusters (a, b, crown)
	# Permanently locked to user-approved OPSI 1 (-15% canopy brightness: albedo_color = 0.83, 0.83, 0.81)
	var fol_atlas := StandardMaterial3D.new()
	fol_atlas.albedo_texture = load_street_tex("street_foliage_atlas.png")
	fol_atlas.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	fol_atlas.albedo_color = Color(0.83, 0.83, 0.81, 1.0)
	fol_atlas.vertex_color_use_as_albedo = true
	fol_atlas.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	fol_atlas.alpha_scissor_threshold = 0.45
	fol_atlas.cull_mode = BaseMaterial3D.CULL_BACK
	fol_atlas.disable_receive_shadows = true
	fol_atlas.roughness = 0.92
	fol_atlas.metallic = 0.0
	fol_atlas.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mats["foliage_atlas"] = fol_atlas

	return mats


static func zone_key_for_pos(pos: Vector3) -> String:
	if pos.z < -22.0:
		return "BG_W" if pos.x < 0.0 else "BG_E"
	var row: String = "N" if pos.z < 1.0 else "S"
	if row == "N" and pos.z < -16.2:
		return "NW_REAR" if pos.x < 0.0 else "NE_REAR"
	if row == "N" and absf(pos.x) > 21.0:
		return "NW_EDGE" if pos.x < 0.0 else "NE_EDGE"
	if row == "S" and pos.x < 0.0:
		return "SW_OUT" if pos.x < -12.0 else "SW_IN"
	return "%s%s" % [row, "W" if pos.x < 0.0 else "E"]


static func lot_cell_key(pos: Vector3) -> String:
	# 5 compact lot columns x 2 terrace rows (+ north gate split) -> EVERY cell AABB <= 11.5 m (<= 6 static / <= 7 walk OmniLights!)
	if pos.z < -12.0 and absf(pos.x) <= 5.0:
		return "N_C2_GATE"
	var row: String = "N" if pos.z < 1.0 else "S"
	var col: String
	if pos.x < -15.5:
		col = "C0"
	elif pos.x < -5.0:
		col = "C1"
	elif pos.x <= 5.0:
		col = "C2"
	elif pos.x <= 15.5:
		col = "C3"
	else:
		col = "C4"
	return "%s_%s" % [row, col]


static func _get_cell_bucket(cells: Dictionary, pos: Vector3) -> Dictionary:
	var ck: String = lot_cell_key(pos)
	if not cells.has(ck):
		var st_op := SurfaceTool.new()
		st_op.begin(Mesh.PRIMITIVE_TRIANGLES)
		var st_gl := SurfaceTool.new()
		st_gl.begin(Mesh.PRIMITIVE_TRIANGLES)
		cells[ck] = {"opaque": st_op, "glass": st_gl, "has_opaque": false, "has_glass": false}
	return cells[ck] as Dictionary


static func commit_lot_cells(parent: Node3D, cells: Dictionary, mats: Dictionary) -> void:
	var keys: Array = cells.keys()
	keys.sort()
	for ck_var in keys:
		var ck: String = str(ck_var)
		var b: Dictionary = cells[ck] as Dictionary
		if bool(b["has_opaque"]):
			var mi := MeshInstance3D.new()
			mi.name = "StreetCell_%s_opaque" % ck
			mi.mesh = (b["opaque"] as SurfaceTool).commit()
			mi.material_override = mats["super_atlas"] as Material
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			parent.add_child(mi)
		if bool(b["has_glass"]):
			var gi := MeshInstance3D.new()
			gi.name = "StreetCell_%s_glass" % ck
			gi.mesh = (b["glass"] as SurfaceTool).commit()
			gi.material_override = mats["glass"] as Material
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(gi)


# --- SurfaceTool Geometry Primitives (Self-Verifying Godot 4 CW Winding + Super-Atlas UV) ---

static func _atlas_uv(uv_01: Vector2, slot: int) -> Vector2:
	var col: int = slot % 4
	var row: int = slot / 4
	var eps: float = 0.004 # 1px guard inside 64x64 slot so Nearest never bleeds across borders
	var u0: float = float(col) * 0.25 + eps
	var v0: float = float(row) * 0.25 + eps
	var span: float = 0.25 - eps * 2.0
	return Vector2(u0 + clampf(uv_01.x, 0.0, 1.0) * span, v0 + clampf(uv_01.y, 0.0, 1.0) * span)


static func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, uva: Vector2, uvb: Vector2, uvc: Vector2, n: Vector3) -> void:
	if (c - a).cross(b - a).dot(n) >= 0.0:
		st.set_normal(n); st.set_uv(uva); st.add_vertex(a)
		st.set_normal(n); st.set_uv(uvb); st.add_vertex(b)
		st.set_normal(n); st.set_uv(uvc); st.add_vertex(c)
	else:
		st.set_normal(n); st.set_uv(uva); st.add_vertex(a)
		st.set_normal(n); st.set_uv(uvc); st.add_vertex(c)
		st.set_normal(n); st.set_uv(uvb); st.add_vertex(b)


static func _add_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, uv0: Vector2, uv1: Vector2, uv2: Vector2, uv3: Vector2, n: Vector3) -> void:
	_add_tri(st, p0, p1, p2, uv0, uv1, uv2, n)
	_add_tri(st, p0, p2, p3, uv0, uv2, uv3, n)


static func add_atlas_box_xf(
	st: SurfaceTool,
	xf: Transform3D,
	size: Vector3,
	center: Vector3,
	slot: int,
	rot_deg: Vector3 = Vector3.ZERO,
	fit_full_panel: bool = false,
	uv_off: Vector2 = Vector2.ZERO
) -> void:
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var l_basis := Basis.from_euler(Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z)))
	var n_basis: Basis = xf.basis.orthonormalized()

	var faces: Array[Array] = [
		[Vector3(-hx, -hy, hz), Vector3(hx, -hy, hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz), Vector3(0, 0, 1), size.x, size.y],
		[Vector3(hx, -hy, -hz), Vector3(-hx, -hy, -hz), Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz), Vector3(0, 0, -1), size.x, size.y],
		[Vector3(hx, -hy, hz), Vector3(hx, -hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, hz), Vector3(1, 0, 0), size.z, size.y],
		[Vector3(-hx, -hy, -hz), Vector3(-hx, -hy, hz), Vector3(-hx, hy, hz), Vector3(-hx, hy, -hz), Vector3(-1, 0, 0), size.z, size.y],
		[Vector3(-hx, hy, hz), Vector3(hx, hy, hz), Vector3(hx, hy, -hz), Vector3(-hx, hy, -hz), Vector3(0, 1, 0), size.x, size.z],
		[Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, -hy, hz), Vector3(-hx, -hy, hz), Vector3(0, -1, 0), size.x, size.z],
	]
	for f in faces:
		var p0: Vector3 = xf * (center + l_basis * (f[0] as Vector3))
		var p1: Vector3 = xf * (center + l_basis * (f[1] as Vector3))
		var p2: Vector3 = xf * (center + l_basis * (f[2] as Vector3))
		var p3: Vector3 = xf * (center + l_basis * (f[3] as Vector3))
		var n: Vector3 = (n_basis * (l_basis * (f[4] as Vector3))).normalized()
		var du: float = 1.0 if fit_full_panel else clampf(float(f[5]) / TILE_METERS, 0.04, 1.0)
		var dv: float = 1.0 if fit_full_panel else clampf(float(f[6]) / TILE_METERS, 0.04, 1.0)
		var ox: float = 0.0 if fit_full_panel else minf(uv_off.x, 1.0 - du)
		var oy: float = 0.0 if fit_full_panel else minf(uv_off.y, 1.0 - dv)
		var uv0: Vector2 = _atlas_uv(Vector2(ox, oy + dv), slot)
		var uv1: Vector2 = _atlas_uv(Vector2(ox + du, oy + dv), slot)
		var uv2: Vector2 = _atlas_uv(Vector2(ox + du, oy), slot)
		var uv3: Vector2 = _atlas_uv(Vector2(ox, oy), slot)
		_add_quad(st, p0, p1, p2, p3, uv0, uv1, uv2, uv3, n)


static func add_atlas_frustum_xf(
	st: SurfaceTool,
	xf: Transform3D,
	r_bot: float,
	r_top: float,
	y_bot: float,
	y_top: float,
	sides: int,
	slot: int,
	offset_bot: Vector3 = Vector3.ZERO,
	offset_top: Vector3 = Vector3.ZERO,
	cap_top: bool = true,
	cap_bot: bool = false,
	angle_offset: float = 0.0,
	fit_panel_per_side: bool = false
) -> void:
	var h: float = maxf(0.001, y_top - y_bot)
	var avg_circ: float = TAU * (r_bot + r_top) * 0.5
	var side_w: float = avg_circ / float(sides)
	var u_side: float = 1.0 if fit_panel_per_side else clampf(side_w / TILE_METERS, 0.06, 1.0)
	var v_side: float = 1.0 if fit_panel_per_side else clampf(h / TILE_METERS, 0.05, 1.0)
	var c_bot := xf * Vector3(offset_bot.x, y_bot + offset_bot.y, offset_bot.z)
	var c_top := xf * Vector3(offset_top.x, y_top + offset_top.y, offset_top.z)
	var n_basis: Basis = xf.basis.orthonormalized()

	for i in sides:
		var a0: float = angle_offset + float(i) / float(sides) * TAU
		var a1: float = angle_offset + float(i + 1) / float(sides) * TAU
		var p0: Vector3 = xf * (Vector3(offset_bot.x, y_bot + offset_bot.y, offset_bot.z) + Vector3(cos(a0) * r_bot, 0.0, sin(a0) * r_bot))
		var p1: Vector3 = xf * (Vector3(offset_bot.x, y_bot + offset_bot.y, offset_bot.z) + Vector3(cos(a1) * r_bot, 0.0, sin(a1) * r_bot))
		var p2: Vector3 = xf * (Vector3(offset_top.x, y_top + offset_top.y, offset_top.z) + Vector3(cos(a1) * r_top, 0.0, sin(a1) * r_top))
		var p3: Vector3 = xf * (Vector3(offset_top.x, y_top + offset_top.y, offset_top.z) + Vector3(cos(a0) * r_top, 0.0, sin(a0) * r_top))
		var mid_a: float = (a0 + a1) * 0.5
		var rad_out: Vector3 = (n_basis * Vector3(cos(mid_a), 0.0, sin(mid_a))).normalized()
		var n: Vector3 = (p1 - p0).cross(p3 - p0).normalized()
		if n.length_squared() < 0.001:
			n = rad_out
		elif n.dot(rad_out) < 0.0:
			n = -n

		var uv0: Vector2 = _atlas_uv(Vector2(0.0, v_side), slot)
		var uv1: Vector2 = _atlas_uv(Vector2(u_side, v_side), slot)
		var uv2: Vector2 = _atlas_uv(Vector2(u_side, 0.0), slot)
		var uv3: Vector2 = _atlas_uv(Vector2(0.0, 0.0), slot)
		_add_quad(st, p0, p1, p2, p3, uv0, uv1, uv2, uv3, n)

		if cap_top and r_top > 0.004:
			var r_uv: float = clampf(r_top / TILE_METERS, 0.05, 0.45)
			_add_tri(
				st, c_top, p3, p2,
				_atlas_uv(Vector2(0.5, 0.5), slot),
				_atlas_uv(Vector2(0.5 + cos(a0) * r_uv, 0.5 + sin(a0) * r_uv), slot),
				_atlas_uv(Vector2(0.5 + cos(a1) * r_uv, 0.5 + sin(a1) * r_uv), slot),
				n_basis * Vector3.UP
			)
		if cap_bot and r_bot > 0.004:
			var r_uv_b: float = clampf(r_bot / TILE_METERS, 0.05, 0.45)
			_add_tri(
				st, c_bot, p1, p0,
				_atlas_uv(Vector2(0.5, 0.5), slot),
				_atlas_uv(Vector2(0.5 + cos(a1) * r_uv_b, 0.5 + sin(a1) * r_uv_b), slot),
				_atlas_uv(Vector2(0.5 + cos(a0) * r_uv_b, 0.5 + sin(a0) * r_uv_b), slot),
				n_basis * Vector3.DOWN
			)


static func _add_glass_frustum_xf(st: SurfaceTool, xf: Transform3D, r_bot: float, r_top: float, y_bot: float, y_top: float, sides: int, angle_offset: float) -> void:
	var c_bot := xf * Vector3(0.0, y_bot, 0.0)
	var c_top := xf * Vector3(0.0, y_top, 0.0)
	for i in sides:
		var a0: float = angle_offset + float(i) / float(sides) * TAU
		var a1: float = angle_offset + float(i + 1) / float(sides) * TAU
		var p0: Vector3 = xf * Vector3(cos(a0) * r_bot, y_bot, sin(a0) * r_bot)
		var p1: Vector3 = xf * Vector3(cos(a1) * r_bot, y_bot, sin(a1) * r_bot)
		var p2: Vector3 = xf * Vector3(cos(a1) * r_top, y_top, sin(a1) * r_top)
		var p3: Vector3 = xf * Vector3(cos(a0) * r_top, y_top, sin(a0) * r_top)
		var mid_a: float = (a0 + a1) * 0.5
		var n := Vector3(cos(mid_a), 0.0, sin(mid_a))
		_add_quad(st, p0, p1, p2, p3, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), n)
		_add_tri(st, c_top, p3, p2, Vector2(0.5, 0.5), Vector2(0, 0), Vector2(1, 0), Vector3.UP)
		_add_tri(st, c_bot, p1, p0, Vector2(0.5, 0.5), Vector2(1, 1), Vector2(0, 1), Vector3.DOWN)


# ==============================================================================
# PILOT 1 (SUPER-ATLAS PER-LOT CELL): 3D GOTHIC WROUGHT-IRON STREETLAMP (2.94 m)
# ==============================================================================
static func append_streetlamp_to_cell(cells: Dictionary, pos: Vector3) -> void:
	var b: Dictionary = _get_cell_bucket(cells, pos)
	var st: SurfaceTool = b["opaque"] as SurfaceTool
	var st_g: SurfaceTool = b["glass"] as SurfaceTool
	var xf := Transform3D(Basis.IDENTITY, pos)

	# Stone plinth (0.00 -> 0.44 m)
	add_atlas_frustum_xf(st, xf, 0.24, 0.21, 0.00, 0.14, 8, SLOT_STONE, Vector3.ZERO, Vector3.ZERO, true, false, PI * 0.125)
	add_atlas_frustum_xf(st, xf, 0.20, 0.16, 0.14, 0.38, 8, SLOT_STONE, Vector3.ZERO, Vector3.ZERO, true, false, PI * 0.125)
	add_atlas_frustum_xf(st, xf, 0.17, 0.12, 0.38, 0.44, 8, SLOT_STONE, Vector3.ZERO, Vector3.ZERO, true, false, PI * 0.125)

	# Wrought-iron base flange + tapered shaft + crossbar + inward-braced scroll brackets
	add_atlas_frustum_xf(st, xf, 0.125, 0.088, 0.44, 0.62, 8, SLOT_IRON, Vector3.ZERO, Vector3.ZERO, true, false, PI * 0.125)
	add_atlas_frustum_xf(st, xf, 0.072, 0.052, 0.62, 2.12, 8, SLOT_IRON, Vector3.ZERO, Vector3.ZERO, true, false, PI * 0.125)
	add_atlas_box_xf(st, xf, Vector3(0.48, 0.045, 0.045), Vector3(0.0, 1.98, 0.0), SLOT_IRON)
	add_atlas_box_xf(st, xf, Vector3(0.038, 0.22, 0.038), Vector3(-0.11, 1.89, 0.0), SLOT_IRON, Vector3(0.0, 0.0, 36.0))
	add_atlas_box_xf(st, xf, Vector3(0.038, 0.22, 0.038), Vector3(0.11, 1.89, 0.0), SLOT_IRON, Vector3(0.0, 0.0, -36.0))

	# Lantern cradle, 4 flared cage ribs, stepped pyramidal hood + finial
	add_atlas_frustum_xf(st, xf, 0.075, 0.17, 2.10, 2.20, 4, SLOT_IRON, Vector3.ZERO, Vector3.ZERO, true, true, PI * 0.25)
	for ang in [PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]:
		add_atlas_frustum_xf(st, xf, 0.022, 0.020, 2.20, 2.60, 4, SLOT_IRON, Vector3(cos(ang) * 0.145, 0.0, sin(ang) * 0.145), Vector3(cos(ang) * 0.195, 0.0, sin(ang) * 0.195), false, false, 0.0)
	add_atlas_frustum_xf(st, xf, 0.27, 0.23, 2.58, 2.64, 4, SLOT_IRON, Vector3.ZERO, Vector3.ZERO, true, true, PI * 0.25)
	add_atlas_frustum_xf(st, xf, 0.22, 0.045, 2.64, 2.82, 4, SLOT_IRON, Vector3.ZERO, Vector3.ZERO, true, false, PI * 0.25)
	add_atlas_frustum_xf(st, xf, 0.032, 0.008, 2.82, 2.96, 4, SLOT_IRON, Vector3.ZERO, Vector3.ZERO, true, false, PI * 0.25)

	# Aged brass accents
	add_atlas_frustum_xf(st, xf, 0.092, 0.088, 1.12, 1.18, 8, SLOT_BRASS, Vector3.ZERO, Vector3.ZERO, true, true, PI * 0.125)
	add_atlas_frustum_xf(st, xf, 0.082, 0.086, 2.04, 2.11, 8, SLOT_BRASS, Vector3.ZERO, Vector3.ZERO, true, true, PI * 0.125)
	add_atlas_box_xf(st, xf, Vector3(0.06, 0.06, 0.06), Vector3(-0.24, 1.98, 0.0), SLOT_BRASS)
	add_atlas_box_xf(st, xf, Vector3(0.06, 0.06, 0.06), Vector3(0.24, 1.98, 0.0), SLOT_BRASS)
	add_atlas_frustum_xf(st, xf, 0.052, 0.032, 2.80, 2.86, 6, SLOT_BRASS, Vector3.ZERO, Vector3.ZERO, true, true, 0.0)

	# Emissive lantern glass
	_add_glass_frustum_xf(st_g, xf, 0.115, 0.155, 2.21, 2.58, 4, PI * 0.25)
	b["has_opaque"] = true
	b["has_glass"] = true


static func append_standing_lantern_to_cell(cells: Dictionary, pos: Vector3) -> void:
	var b: Dictionary = _get_cell_bucket(cells, pos)
	var st: SurfaceTool = b["opaque"] as SurfaceTool
	var xf := Transform3D(Basis.IDENTITY, pos)

	add_atlas_box_xf(st, xf, Vector3(0.56, 0.24, 0.56), Vector3(0.0, 0.12, 0.0), SLOT_STONE)
	add_atlas_box_xf(st, xf, Vector3(0.40, 0.42, 0.40), Vector3(0.0, 0.45, 0.0), SLOT_WET_STONE)
	add_atlas_box_xf(st, xf, Vector3(0.46, 0.08, 0.46), Vector3(0.0, 0.70, 0.0), SLOT_IRON)
	for r in [Vector2(-0.15, -0.15), Vector2(0.15, -0.15), Vector2(-0.15, 0.15), Vector2(0.15, 0.15)]:
		add_atlas_box_xf(st, xf, Vector3(0.05, 0.36, 0.05), Vector3(r.x, 0.91, r.y), SLOT_IRON_DARK)
	add_atlas_box_xf(st, xf, Vector3(0.52, 0.10, 0.52), Vector3(0.0, 1.12, 0.0), SLOT_IRON)
	add_atlas_box_xf(st, xf, Vector3(0.26, 0.12, 0.26), Vector3(0.0, 1.22, 0.0), SLOT_BRASS)
	b["has_opaque"] = true


# ==============================================================================
# PILOT 2 (SUPER-ATLAS PER-LOT CELL): 3D WROUGHT-IRON & OAK PLAZA BENCH (1.90 m)
# ==============================================================================
static func append_bench_to_cell(cells: Dictionary, pos: Vector3, yaw_rad: float) -> void:
	var b: Dictionary = _get_cell_bucket(cells, pos)
	var st: SurfaceTool = b["opaque"] as SurfaceTool
	var xf := Transform3D(Basis(Vector3.UP, yaw_rad), pos)

	for sx in [-0.76, 0.76]:
		for sz in [-0.24, 0.22]:
			add_atlas_box_xf(st, xf, Vector3(0.14, 0.06, 0.14), Vector3(sx, 0.03, sz), SLOT_STONE)

	for sx in [-0.76, 0.76]:
		add_atlas_box_xf(st, xf, Vector3(0.065, 0.42, 0.065), Vector3(sx, 0.25, 0.21), SLOT_IRON)
		add_atlas_box_xf(st, xf, Vector3(0.065, 0.42, 0.065), Vector3(sx, 0.25, -0.22), SLOT_IRON)
		add_atlas_box_xf(st, xf, Vector3(0.055, 0.055, 0.46), Vector3(sx, 0.17, -0.005), SLOT_IRON)
		add_atlas_box_xf(st, xf, Vector3(0.065, 0.06, 0.54), Vector3(sx, 0.43, -0.005), SLOT_IRON)
		add_atlas_box_xf(st, xf, Vector3(0.04, 0.32, 0.04), Vector3(sx, 0.30, 0.0), SLOT_IRON, Vector3(44.0, 0.0, 0.0))
		add_atlas_box_xf(st, xf, Vector3(0.06, 0.48, 0.055), Vector3(sx, 0.65, -0.265), SLOT_IRON, Vector3(-12.0, 0.0, 0.0))
		add_atlas_box_xf(st, xf, Vector3(0.06, 0.19, 0.055), Vector3(sx, 0.53, 0.21), SLOT_IRON)
		add_atlas_box_xf(st, xf, Vector3(0.075, 0.055, 0.50), Vector3(sx, 0.635, -0.02), SLOT_IRON)

	add_atlas_box_xf(st, xf, Vector3(0.055, 0.055, 0.48), Vector3(0.0, 0.42, -0.01), SLOT_IRON)
	add_atlas_box_xf(st, xf, Vector3(0.05, 0.44, 0.045), Vector3(0.0, 0.64, -0.26), SLOT_IRON, Vector3(-12.0, 0.0, 0.0))
	add_atlas_box_xf(st, xf, Vector3(1.54, 0.045, 0.045), Vector3(0.0, 0.20, -0.14), SLOT_IRON)

	var seat_zs: Array[float] = [0.18, 0.015, -0.15]
	for i in seat_zs.size():
		add_atlas_box_xf(st, xf, Vector3(1.90, 0.052, 0.145), Vector3(0.0, 0.475 - float(i) * 0.006, seat_zs[i]), SLOT_OAK, Vector3(-3.0, 0.0, 0.0), false, Vector2(0.0, float(i) * 0.22))

	add_atlas_box_xf(st, xf, Vector3(1.90, 0.13, 0.048), Vector3(0.0, 0.65, -0.245), SLOT_OAK, Vector3(-12.0, 0.0, 0.0), false, Vector2(0.05, 0.0))
	add_atlas_box_xf(st, xf, Vector3(1.90, 0.135, 0.048), Vector3(0.0, 0.81, -0.28), SLOT_OAK, Vector3(-12.0, 0.0, 0.0), false, Vector2(0.05, 0.25))

	for sx in [-0.76, 0.76]:
		add_atlas_box_xf(st, xf, Vector3(0.085, 0.07, 0.07), Vector3(sx, 0.638, 0.235), SLOT_BRASS)
		add_atlas_box_xf(st, xf, Vector3(0.05, 0.04, 0.055), Vector3(sx, 0.81, -0.255), SLOT_BRASS)
		add_atlas_box_xf(st, xf, Vector3(0.05, 0.04, 0.055), Vector3(sx, 0.65, -0.22), SLOT_BRASS)

	b["has_opaque"] = true


# ==============================================================================
# TAHAP 16C-1: UPGRADED 3D MEDIEVAL PLAZA TABLE & 4 TURNED STOOLS (SUPER-ATLAS)
# ==============================================================================
static func append_plaza_table_to_cell(cells: Dictionary, pos: Vector3) -> void:
	var b: Dictionary = _get_cell_bucket(cells, pos)
	var st: SurfaceTool = b["opaque"] as SurfaceTool
	var xf := Transform3D(Basis.IDENTITY, pos)

	# Heavy chamfered oak plank tabletop (1.56 x 0.08 x 0.90 m at y=0.66 m) + indigo-gold woven table runner!
	add_atlas_box_xf(st, xf, Vector3(1.56, 0.08, 0.90), Vector3(0.0, 0.66, 0.0), SLOT_OAK)
	add_atlas_box_xf(st, xf, Vector3(1.44, 0.05, 0.78), Vector3(0.0, 0.595, 0.0), SLOT_DARK_OAK)
	add_atlas_box_xf(st, xf, Vector3(0.46, 0.014, 0.92), Vector3(0.0, 0.706, 0.0), SLOT_CLOTH_RUNNER, Vector3.ZERO, true)
	# Corner iron binding brackets & brass rivets on tabletop
	for sx in [-0.74, 0.74]:
		for sz in [-0.41, 0.41]:
			add_atlas_box_xf(st, xf, Vector3(0.11, 0.088, 0.11), Vector3(sx, 0.66, sz), SLOT_IRON_DARK)

	# Heavy dark-oak A-frame trestle legs + lower foot beams + central stretcher beam
	for sx in [-0.56, 0.56]:
		add_atlas_box_xf(st, xf, Vector3(0.11, 0.08, 0.76), Vector3(sx, 0.04, 0.0), SLOT_DARK_OAK)
		add_atlas_box_xf(st, xf, Vector3(0.10, 0.56, 0.11), Vector3(sx, 0.34, -0.22), SLOT_DARK_OAK, Vector3(14.0, 0.0, 0.0))
		add_atlas_box_xf(st, xf, Vector3(0.10, 0.56, 0.11), Vector3(sx, 0.34, 0.22), SLOT_DARK_OAK, Vector3(-14.0, 0.0, 0.0))
		add_atlas_box_xf(st, xf, Vector3(0.12, 0.06, 0.14), Vector3(sx, 0.24, 0.0), SLOT_IRON_DARK)
	add_atlas_box_xf(st, xf, Vector3(1.24, 0.08, 0.09), Vector3(0.0, 0.24, 0.0), SLOT_DARK_OAK)

	# 4 Turned medieval oak stools (2 south + 2 north) with iron ring braces & brass center studs
	for sx in [-0.46, 0.46]:
		for sz in [-0.66, 0.66]:
			var s_off := Vector3(sx, 0.0, sz)
			add_atlas_frustum_xf(st, xf, 0.22, 0.23, 0.37, 0.43, 8, SLOT_OAK, s_off, s_off, true, true, PI * 0.125)
			add_atlas_frustum_xf(st, xf, 0.19, 0.18, 0.15, 0.19, 8, SLOT_IRON_DARK, s_off, s_off, false, false, PI * 0.125)
			# 3 splayed turned stool legs
			for li in 3:
				var la: float = float(li) * (TAU / 3.0) + (0.5 if sz > 0.0 else -0.5)
				var b_leg := s_off + Vector3(cos(la) * 0.18, 0.0, sin(la) * 0.18)
				var t_leg := s_off + Vector3(cos(la) * 0.12, 0.0, sin(la) * 0.12)
				add_atlas_frustum_xf(st, xf, 0.036, 0.032, 0.00, 0.38, 4, SLOT_DARK_OAK, b_leg, t_leg, false, false, 0.0)

	# Crafted wrought-iron mini tabletop lantern cage (candle glass added separately to _flame_nodes)
	add_atlas_box_xf(st, xf, Vector3(0.20, 0.04, 0.20), Vector3(0.0, 0.725, 0.0), SLOT_IRON)
	for rx in [-0.07, 0.07]:
		for rz in [-0.07, 0.07]:
			add_atlas_box_xf(st, xf, Vector3(0.022, 0.16, 0.022), Vector3(rx, 0.82, rz), SLOT_IRON_DARK)
	add_atlas_box_xf(st, xf, Vector3(0.22, 0.045, 0.22), Vector3(0.0, 0.91, 0.0), SLOT_IRON)
	add_atlas_box_xf(st, xf, Vector3(0.11, 0.05, 0.11), Vector3(0.0, 0.955, 0.0), SLOT_BRASS)

	b["has_opaque"] = true


# ==============================================================================
# TAHAP 16C-1 (BAGIAN B): 3D MOONLIT FOUNTAIN — STONEWORK (SUPER-ATLAS) + FLOWING WATER (+3 DC MAX)
# ==============================================================================
static func append_fountain_stone_to_cell(cells: Dictionary, pos: Vector3) -> void:
	var b: Dictionary = _get_cell_bucket(cells, pos)
	var st: SurfaceTool = b["opaque"] as SurfaceTool
	var xf := Transform3D(Basis.IDENTITY, pos)

	# 1. Outer stepped octagonal stone base plinth (y=0.00..0.14 m, r=1.24 -> 1.20 m)
	add_atlas_frustum_xf(st, xf, 1.24, 1.21, 0.00, 0.14, 8, SLOT_STONE, Vector3.ZERO, Vector3.ZERO, true, false, PI * 0.125)

	# 2. Octagonal exterior basin wall decorated with Nano Banana crescent-moon & wave carved relief (y=0.14..0.54 m)
	add_atlas_frustum_xf(st, xf, 1.19, 1.19, 0.14, 0.54, 8, SLOT_FOUNTAIN_RELIEF, Vector3.ZERO, Vector3.ZERO, false, false, PI * 0.125, true)

	# 3. Recessed hollow coping stone rim (8 chamfered coping slabs framing real recessed basin cavity!)
	for i in 8:
		var ang: float = (float(i) + 0.5) / 8.0 * TAU + PI * 0.125
		var rim_r: float = 1.06
		var rim_c := Vector3(cos(ang) * rim_r, 0.565, sin(ang) * rim_r)
		var rot_y: float = -rad_to_deg(ang) + 90.0
		add_atlas_box_xf(st, xf, Vector3(0.92, 0.10, 0.22), rim_c, SLOT_STONE, Vector3(0.0, rot_y, 0.0))
		# Decorative corner stone pilasters between relief panels
		var c_ang: float = float(i) / 8.0 * TAU + PI * 0.125
		var pc := Vector3(cos(c_ang) * 1.17, 0.34, sin(c_ang) * 1.17)
		add_atlas_box_xf(st, xf, Vector3(0.12, 0.42, 0.12), pc, SLOT_STONE, Vector3(0.0, -rad_to_deg(c_ang), 0.0))

	# 4. Inner dark damp pool floor (y=0.22 m)
	add_atlas_frustum_xf(st, xf, 1.04, 1.04, 0.16, 0.24, 8, SLOT_WET_STONE, Vector3.ZERO, Vector3.ZERO, true, false, PI * 0.125)

	# 5. Sculpted central wet-stone pedestal + brass collar (y=0.24..1.26 m)
	add_atlas_frustum_xf(st, xf, 0.42, 0.34, 0.24, 0.52, 8, SLOT_WET_STONE, Vector3.ZERO, Vector3.ZERO, true, false, PI * 0.125)
	add_atlas_frustum_xf(st, xf, 0.28, 0.21, 0.52, 0.90, 8, SLOT_WET_STONE, Vector3.ZERO, Vector3.ZERO, true, false, PI * 0.125)
	add_atlas_frustum_xf(st, xf, 0.26, 0.26, 0.88, 0.97, 8, SLOT_BRASS, Vector3.ZERO, Vector3.ZERO, true, true, PI * 0.125)
	add_atlas_frustum_xf(st, xf, 0.21, 0.29, 0.97, 1.26, 8, SLOT_WET_STONE, Vector3.ZERO, Vector3.ZERO, true, false, PI * 0.125)

	# 6. Upper tiered catch basin (y=1.24..1.52 m, r=0.26 -> 0.62 m) + 8 brass spillway spouts!
	add_atlas_frustum_xf(st, xf, 0.26, 0.62, 1.24, 1.44, 8, SLOT_WET_STONE, Vector3.ZERO, Vector3.ZERO, false, true, PI * 0.125)
	add_atlas_frustum_xf(st, xf, 0.64, 0.62, 1.44, 1.52, 8, SLOT_STONE, Vector3.ZERO, Vector3.ZERO, false, true, PI * 0.125)
	for i in 8:
		var sang: float = float(i) / 8.0 * TAU
		var sp_c := Vector3(cos(sang) * 0.61, 1.485, sin(sang) * 0.61)
		add_atlas_box_xf(st, xf, Vector3(0.11, 0.055, 0.14), sp_c, SLOT_BRASS, Vector3(0.0, -rad_to_deg(sang) + 90.0, 0.0))

	# 7. Upper spire stem & carved brass nocturnal moon finial nozzle (y=1.46..2.38 m)
	add_atlas_frustum_xf(st, xf, 0.18, 0.11, 1.44, 1.88, 8, SLOT_WET_STONE, Vector3.ZERO, Vector3.ZERO, true, false, PI * 0.125)
	add_atlas_frustum_xf(st, xf, 0.13, 0.08, 1.88, 2.16, 8, SLOT_STONE, Vector3.ZERO, Vector3.ZERO, true, false, PI * 0.125)
	add_atlas_frustum_xf(st, xf, 0.12, 0.055, 2.16, 2.28, 8, SLOT_BRASS, Vector3.ZERO, Vector3.ZERO, true, true, PI * 0.125)
	add_atlas_frustum_xf(st, xf, 0.045, 0.015, 2.28, 2.40, 6, SLOT_BRASS, Vector3.ZERO, Vector3.ZERO, true, false, 0.0)

	b["has_opaque"] = true


static func _add_water_disc(st: SurfaceTool, y: float, radius: float, sides: int = 16) -> void:
	var c := Vector3(0.0, y, 0.0)
	for i in sides:
		var a0: float = float(i) / float(sides) * TAU
		var a1: float = float(i + 1) / float(sides) * TAU
		var p0 := Vector3(cos(a0) * radius, y, sin(a0) * radius)
		var p1 := Vector3(cos(a1) * radius, y, sin(a1) * radius)
		var uv0 := Vector2(0.5 + cos(a0) * 0.5, 0.5 + sin(a0) * 0.5)
		var uv1 := Vector2(0.5 + cos(a1) * 0.5, 0.5 + sin(a1) * 0.5)
		_add_tri(st, c, p0, p1, Vector2(0.5, 0.5), uv0, uv1, Vector3.UP)


static func _add_curved_water_ribbon(
	st: SurfaceTool,
	angle_rad: float,
	r_start: float,
	y_start: float,
	r_end: float,
	y_end: float,
	arc_lift: float,
	w_start: float,
	w_end: float,
	segs: int = 6
) -> void:
	var dir_r := Vector3(cos(angle_rad), 0.0, sin(angle_rad))
	var tang := Vector3(-sin(angle_rad), 0.0, cos(angle_rad))
	for s in segs:
		var t0: float = float(s) / float(segs)
		var t1: float = float(s + 1) / float(segs)
		var r0: float = lerpf(r_start, r_end, t0)
		var r1: float = lerpf(r_start, r_end, t1)
		# Parabolic gravity drop + slight upward arc at nozzle
		var y0: float = lerpf(y_start, y_end, t0 * t0) + arc_lift * sin(t0 * PI)
		var y1: float = lerpf(y_start, y_end, t1 * t1) + arc_lift * sin(t1 * PI)
		var hw0: float = lerpf(w_start, w_end, t0) * 0.5
		var hw1: float = lerpf(w_start, w_end, t1) * 0.5

		var c0 := dir_r * r0 + Vector3(0.0, y0, 0.0)
		var c1 := dir_r * r1 + Vector3(0.0, y1, 0.0)
		var p0 := c0 - tang * hw0
		var p1 := c0 + tang * hw0
		var p2 := c1 + tang * hw1
		var p3 := c1 - tang * hw1
		_add_quad(st, p0, p1, p2, p3, Vector2(0.0, t0), Vector2(1.0, t0), Vector2(1.0, t1), Vector2(0.0, t1), dir_r)


static func build_fountain_water_nodes(parent: Node3D) -> void:
	# Builds EXACTLY 3 lightweight water render objects (+3 Draw Calls MAX, cast_shadow = OFF, 0 new OmniLights):
	# 1) FountainWaterPool (lower + upper basin surfaces w/ quantized animated ripple rings)
	# 2) FountainWaterCurtains (4 upper arcing finial jets + 8 lower pouring curtains w/ pixel vertical UV scroll)
	# 3) FountainDropletsMM (1 MultiMeshInstance3D of 38 vertex-shader animated droplets, splashes & base mist)

	# --- +1 DC: Animated Pixel Pool & Upper Basin Water Surface ---
	var st_pool := SurfaceTool.new()
	st_pool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_water_disc(st_pool, 0.50, 1.03, 16) # Lower main pool
	_add_water_disc(st_pool, 1.47, 0.55, 12) # Upper catch basin
	var pool_mat := ShaderMaterial.new()
	pool_mat.shader = load(SHADER_DIR + "fountain_water_pool.gdshader") as Shader
	var mi_pool := MeshInstance3D.new()
	mi_pool.name = "FountainWaterPool"
	mi_pool.mesh = st_pool.commit()
	mi_pool.material_override = pool_mat
	mi_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi_pool)

	# --- +2 DC: Animated Falling Water Curtains & Upper Finial Arcing Jets ---
	var st_curt := SurfaceTool.new()
	st_curt.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 4 upper arcing water jets spouting out of top finial into upper basin
	for i in 4:
		var ang_u: float = float(i) * (TAU * 0.25) + PI * 0.25
		_add_curved_water_ribbon(st_curt, ang_u, 0.04, 2.24, 0.40, 1.46, 0.20, 0.07, 0.15, 6)
	# 8 lower tiered water curtains spilling out of the 8 brass spouts into lower pool impact ring
	for i in 8:
		var ang_l: float = float(i) / 8.0 * TAU
		_add_curved_water_ribbon(st_curt, ang_l, 0.62, 1.48, 0.72, 0.48, 0.05, 0.20, 0.30, 6)
	var curt_mat := ShaderMaterial.new()
	curt_mat.shader = load(SHADER_DIR + "fountain_water_curtain.gdshader") as Shader
	var mi_curt := MeshInstance3D.new()
	mi_curt.name = "FountainWaterCurtains"
	mi_curt.mesh = st_curt.commit()
	mi_curt.material_override = curt_mat
	mi_curt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi_curt)

	# --- +3 DC: Single MultiMeshInstance3D Vertex-Shader Droplets, Splashes & Base Mist (38 instances) ---
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	var total_inst: int = 38 # 12 upper jet drops + 18 pool splash drops + 8 base mist puffs
	mm.instance_count = total_inst
	# Explicit custom_aabb guarantees OpenGL 3.3 frustum culling NEVER skips vertex-shader offset droplets!
	mm.custom_aabb = AABB(Vector3(-1.4, 0.0, -1.4), Vector3(2.8, 3.0, 2.8))

	var rng := RandomNumberGenerator.new()
	rng.seed = 16042026 + 55
	var idx: int = 0
	# 12 upper arcing droplets
	for i in 12:
		var ang: float = float(i % 4) * (TAU * 0.25) + PI * 0.25 + rng.randf_range(-0.18, 0.18)
		mm.set_instance_transform(idx, Transform3D.IDENTITY)
		mm.set_instance_custom_data(idx, Color(float(i) / 12.0, ang, 0.0, rng.randf_range(0.85, 1.18)))
		idx += 1
	# 18 bouncing splash droplets around the 8 lower pool impact points
	for i in 18:
		var ang: float = float(i % 8) / 8.0 * TAU + rng.randf_range(-0.22, 0.22)
		mm.set_instance_transform(idx, Transform3D.IDENTITY)
		mm.set_instance_custom_data(idx, Color(rng.randf(), ang, 0.5, rng.randf_range(0.95, 1.35)))
		idx += 1
	# 8 subtle quantized base mist puffs around cascade impact ring
	for i in 8:
		var ang: float = float(i) / 8.0 * TAU + 0.15
		mm.set_instance_transform(idx, Transform3D.IDENTITY)
		mm.set_instance_custom_data(idx, Color(float(i) / 8.0, ang, 1.0, rng.randf_range(0.45, 0.65)))
		idx += 1

	var drop_mat := ShaderMaterial.new()
	drop_mat.shader = load(SHADER_DIR + "fountain_droplets_mm.gdshader") as Shader
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "FountainDropletsMM"
	mmi.multimesh = mm
	mmi.material_override = drop_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 2.0
	parent.add_child(mmi)


# ==============================================================================
# PILOT 3 (16B-FIX + OPSI 1 LOCKED): ORGANIC 3D MULTI-TIER NIGHT OAK TREES (11-12 cards/tree)
# ==============================================================================
static func _add_limb_xf(st: SurfaceTool, xf: Transform3D, p_start: Vector3, p_end: Vector3, r_start: float, r_end: float, sides: int = 4) -> void:
	var dir: Vector3 = p_end - p_start
	var length: float = dir.length()
	if length < 0.01:
		return
	var axis_y: Vector3 = dir / length
	var ref_up := Vector3.FORWARD if absf(axis_y.dot(Vector3.UP)) > 0.92 else Vector3.UP
	var axis_x: Vector3 = ref_up.cross(axis_y).normalized()
	var axis_z: Vector3 = axis_y.cross(axis_x).normalized()
	var avg_circ: float = TAU * (r_start + r_end) * 0.5
	var u_total: float = maxf(0.18, avg_circ / TILE_METERS)
	var v_total: float = length / TILE_METERS
	var n_basis: Basis = xf.basis.orthonormalized()

	for i in sides:
		var a0: float = float(i) / float(sides) * TAU
		var a1: float = float(i + 1) / float(sides) * TAU
		var d0: Vector3 = axis_x * cos(a0) + axis_z * sin(a0)
		var d1: Vector3 = axis_x * cos(a1) + axis_z * sin(a1)
		var q0: Vector3 = xf * (p_start + d0 * r_start)
		var q1: Vector3 = xf * (p_start + d1 * r_start)
		var q2: Vector3 = xf * (p_end + d1 * r_end)
		var q3: Vector3 = xf * (p_end + d0 * r_end)
		var n: Vector3 = (n_basis * (d0 + d1).normalized() + Vector3(0.0, 0.14, 0.0)).normalized()
		var u0: float = float(i) / float(sides) * u_total
		var u1: float = float(i + 1) / float(sides) * u_total
		_add_quad(st, q0, q1, q2, q3, Vector2(u0, v_total), Vector2(u1, v_total), Vector2(u1, 0.0), Vector2(u0, 0.0), n)


static func _add_trunk_loft_xf(st: SurfaceTool, xf: Transform3D, rings: Array[Array], sides: int = 6) -> void:
	var v_accum: float = 0.0
	var n_basis: Basis = xf.basis.orthonormalized()
	for r_i in range(rings.size() - 1):
		var c0: Vector3 = rings[r_i][0] as Vector3
		var rad0: float = float(rings[r_i][1])
		var c1: Vector3 = rings[r_i + 1][0] as Vector3
		var rad1: float = float(rings[r_i + 1][1])
		var seg_len: float = maxf(0.01, c1.distance_to(c0))
		var v0: float = v_accum / TILE_METERS
		var v1: float = (v_accum + seg_len) / TILE_METERS
		v_accum += seg_len
		var u_total: float = maxf(0.35, TAU * (rad0 + rad1) * 0.5 / TILE_METERS)
		for i in sides:
			var a0: float = float(i) / float(sides) * TAU
			var a1: float = float(i + 1) / float(sides) * TAU
			var p0: Vector3 = xf * (c0 + Vector3(cos(a0) * rad0, 0.0, sin(a0) * rad0))
			var p1: Vector3 = xf * (c0 + Vector3(cos(a1) * rad0, 0.0, sin(a1) * rad0))
			var p2: Vector3 = xf * (c1 + Vector3(cos(a1) * rad1, 0.0, sin(a1) * rad1))
			var p3: Vector3 = xf * (c1 + Vector3(cos(a0) * rad1, 0.0, sin(a0) * rad1))
			var mid_a: float = (a0 + a1) * 0.5
			var n: Vector3 = (n_basis * Vector3(cos(mid_a), 0.16, sin(mid_a))).normalized()
			var u0: float = float(i) / float(sides) * u_total
			var u1: float = float(i + 1) / float(sides) * u_total
			_add_quad(st, p0, p1, p2, p3, Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1), n)


static func _add_atlas_foliage_card(
	st: SurfaceTool,
	xf: Transform3D,
	center: Vector3,
	width: float,
	height: float,
	yaw_deg: float,
	pitch_deg: float,
	roll_deg: float,
	canopy_center: Vector3,
	atlas_quad: int,
	tier_col: Color,
	flip_u: bool = false
) -> void:
	var eps: float = 0.004
	var u_min: float = (0.5 if atlas_quad == 1 else 0.0) + eps
	var u_max: float = (1.0 if atlas_quad == 1 else 0.5) - eps
	var v_min: float = (0.5 if atlas_quad == 2 else 0.0) + eps
	var v_max: float = (1.0 if atlas_quad == 2 else 0.5) - eps

	var local_basis := Basis.from_euler(Vector3(deg_to_rad(pitch_deg), deg_to_rad(yaw_deg), deg_to_rad(roll_deg)))
	var hw: float = width * 0.5
	var hh: float = height * 0.5
	var p0: Vector3 = xf * (center + local_basis * Vector3(-hw, -hh, 0.0))
	var p1: Vector3 = xf * (center + local_basis * Vector3(hw, -hh, 0.0))
	var p2: Vector3 = xf * (center + local_basis * Vector3(hw, hh, 0.0))
	var p3: Vector3 = xf * (center + local_basis * Vector3(-hw, hh, 0.0))

	var w_cc: Vector3 = xf * canopy_center
	var n0: Vector3 = ((p0 - w_cc).normalized() + Vector3(0.0, 0.58, 0.0)).normalized()
	var n1: Vector3 = ((p1 - w_cc).normalized() + Vector3(0.0, 0.58, 0.0)).normalized()
	var n2: Vector3 = ((p2 - w_cc).normalized() + Vector3(0.0, 0.58, 0.0)).normalized()
	var n3: Vector3 = ((p3 - w_cc).normalized() + Vector3(0.0, 0.58, 0.0)).normalized()

	var ul: float = u_max if flip_u else u_min
	var ur: float = u_min if flip_u else u_max
	var uv0 := Vector2(ul, v_max)
	var uv1 := Vector2(ur, v_max)
	var uv2 := Vector2(ur, v_min)
	var uv3 := Vector2(ul, v_min)

	st.set_color(tier_col); st.set_normal(n0); st.set_uv(uv0); st.add_vertex(p0)
	st.set_color(tier_col); st.set_normal(n3); st.set_uv(uv3); st.add_vertex(p3)
	st.set_color(tier_col); st.set_normal(n2); st.set_uv(uv2); st.add_vertex(p2)
	st.set_color(tier_col); st.set_normal(n0); st.set_uv(uv0); st.add_vertex(p0)
	st.set_color(tier_col); st.set_normal(n2); st.set_uv(uv2); st.add_vertex(p2)
	st.set_color(tier_col); st.set_normal(n1); st.set_uv(uv1); st.add_vertex(p1)

	st.set_color(tier_col); st.set_normal(n0); st.set_uv(uv0); st.add_vertex(p0)
	st.set_color(tier_col); st.set_normal(n2); st.set_uv(uv2); st.add_vertex(p2)
	st.set_color(tier_col); st.set_normal(n3); st.set_uv(uv3); st.add_vertex(p3)
	st.set_color(tier_col); st.set_normal(n0); st.set_uv(uv0); st.add_vertex(p0)
	st.set_color(tier_col); st.set_normal(n1); st.set_uv(uv1); st.add_vertex(p1)
	st.set_color(tier_col); st.set_normal(n2); st.set_uv(uv2); st.add_vertex(p2)


static func _append_tree_instance(
	st_bark: SurfaceTool,
	st_fol_core: SurfaceTool,
	st_fol_outer: SurfaceTool,
	xf: Transform3D,
	variant_idx: int,
	seed_offset: int
) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = TREE_SEED + variant_idx * 997 + seed_offset * 131

	var col_t1 := Color(0.24, 0.39, 0.31, 1.0)
	var col_t2 := Color(0.31, 0.49, 0.39, 1.0)
	var col_t3 := Color(0.38, 0.58, 0.46, 1.0)
	var canopy_center := Vector3(0.0, 2.75, 0.0)
	var cards: Array[Array] = []

	if variant_idx == 0:
		var p_fork := Vector3(0.02, 2.24, 0.02)
		_add_trunk_loft_xf(st_bark, xf, [
			[Vector3(0.0, 0.0, 0.0), 0.42],
			[Vector3(-0.02, 0.38, 0.02), 0.31],
			[Vector3(-0.06, 0.98, 0.04), 0.25],
			[Vector3(0.04, 1.66, -0.02), 0.20],
			[p_fork, 0.15],
		], 6)
		for ri in 4:
			var ra: float = float(ri) * (TAU * 0.25) + 0.42
			_add_limb_xf(st_bark, xf, Vector3(cos(ra) * 0.52, -0.02, sin(ra) * 0.52), Vector3(cos(ra) * 0.16, 0.42, sin(ra) * 0.16), 0.09, 0.14, 4)
		for lm in [
			[Vector3(-0.02, 1.72, 0.03), Vector3(-1.02, 2.26, 0.24), 0.13, 0.06],
			[Vector3(0.04, 1.90, -0.02), Vector3(0.98, 2.52, 0.20), 0.13, 0.06],
			[Vector3(0.02, 2.04, -0.03), Vector3(-0.42, 2.98, -0.44), 0.12, 0.055],
			[p_fork, Vector3(0.28, 3.36, -0.08), 0.11, 0.05],
		]:
			_add_limb_xf(st_bark, xf, lm[0] as Vector3, lm[1] as Vector3, float(lm[2]), float(lm[3]), 4)
		cards = [
			[Vector3(-1.08, 2.12, 0.30), 1.68, 1.24, -22.0, -20.0, -8.0, 1, col_t1, false, false],
			[Vector3(1.04, 2.42, 0.26), 1.64, 1.22, 24.0, -22.0, 9.0, 1, col_t1, false, true],
			[Vector3(-0.34, 2.24, -0.56), 1.56, 1.18, -14.0, -18.0, 6.0, 1, col_t1, false, true],
			[Vector3(0.42, 2.18, 0.52), 1.44, 1.10, 16.0, -24.0, -5.0, 1, col_t1, false, false],
			[Vector3(-0.24, 2.80, 0.14), 1.68, 1.44, -12.0, -26.0, -6.0, 0, col_t2, true, false],
			[Vector3(0.32, 2.94, -0.10), 1.66, 1.42, 14.0, -28.0, 7.0, 0, col_t2, true, true],
			[Vector3(-0.88, 2.74, 0.32), 1.50, 1.26, -28.0, -22.0, -10.0, 0, col_t2, false, true],
			[Vector3(0.86, 3.04, 0.22), 1.48, 1.26, 26.0, -24.0, 11.0, 0, col_t2, false, false],
			[Vector3(-0.18, 3.00, -0.58), 1.54, 1.30, 8.0, -22.0, -4.0, 0, col_t2, false, false],
			[Vector3(0.24, 3.78, 0.08), 1.58, 1.32, 10.0, -26.0, 6.0, 2, col_t3, false, false],
			[Vector3(-0.48, 3.46, 0.22), 1.44, 1.20, -20.0, -24.0, -9.0, 2, col_t3, false, true],
			[Vector3(-0.08, 3.64, -0.34), 1.46, 1.22, -6.0, -30.0, 4.0, 2, col_t3, false, false],
		]
	else:
		canopy_center = Vector3(0.18, 2.58, 0.02)
		var p_fork := Vector3(0.16, 2.14, 0.04)
		_add_trunk_loft_xf(st_bark, xf, [
			[Vector3(0.0, 0.0, 0.0), 0.43],
			[Vector3(0.08, 0.36, 0.02), 0.32],
			[Vector3(0.20, 0.90, 0.04), 0.25],
			[Vector3(0.26, 1.54, -0.02), 0.20],
			[p_fork, 0.15],
		], 6)
		for ra in [0.22, 2.28, 4.38]:
			_add_limb_xf(st_bark, xf, Vector3(cos(ra) * 0.54, -0.02, sin(ra) * 0.50), Vector3(cos(ra) * 0.16 + 0.06, 0.44, sin(ra) * 0.15), 0.095, 0.14, 4)
		for lm in [
			[Vector3(0.22, 1.56, 0.02), Vector3(1.04, 1.98, 0.16), 0.13, 0.058],
			[Vector3(0.16, 1.84, 0.03), Vector3(-0.84, 2.40, 0.14), 0.125, 0.056],
			[Vector3(0.18, 2.02, -0.03), Vector3(0.46, 2.74, -0.38), 0.11, 0.052],
			[p_fork, Vector3(0.26, 2.86, -0.08), 0.105, 0.048],
		]:
			_add_limb_xf(st_bark, xf, lm[0] as Vector3, lm[1] as Vector3, float(lm[2]), float(lm[3]), 4)
		cards = [
			[Vector3(1.20, 1.98, 0.28), 1.72, 1.20, 26.0, -20.0, 10.0, 1, col_t1, false, false],
			[Vector3(-0.90, 2.38, 0.26), 1.58, 1.18, -24.0, -22.0, -8.0, 1, col_t1, false, true],
			[Vector3(0.28, 2.14, 0.48), 1.44, 1.08, 10.0, -24.0, 4.0, 1, col_t1, false, true],
			[Vector3(0.46, 2.26, -0.54), 1.54, 1.16, 18.0, -20.0, -6.0, 1, col_t1, false, false],
			[Vector3(0.02, 2.74, 0.12), 1.66, 1.38, -8.0, -26.0, -5.0, 0, col_t2, true, false],
			[Vector3(0.46, 2.80, -0.10), 1.64, 1.36, 16.0, -28.0, 8.0, 0, col_t2, true, true],
			[Vector3(-0.62, 2.88, 0.28), 1.48, 1.24, -22.0, -22.0, -9.0, 0, col_t2, false, true],
			[Vector3(0.88, 2.64, 0.20), 1.52, 1.24, 24.0, -24.0, 10.0, 0, col_t2, false, false],
			[Vector3(0.40, 3.50, 0.12), 1.56, 1.28, 14.0, -26.0, 8.0, 2, col_t3, false, false],
			[Vector3(-0.24, 3.28, 0.24), 1.46, 1.20, -16.0, -24.0, -7.0, 2, col_t3, false, true],
			[Vector3(0.14, 3.40, -0.34), 1.46, 1.20, 6.0, -30.0, 4.0, 2, col_t3, false, false],
		]

	for c in cards:
		var jitter := Vector3(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.04, 0.04), rng.randf_range(-0.04, 0.04))
		var target_st: SurfaceTool = st_fol_core if bool(c[8]) else st_fol_outer
		_add_atlas_foliage_card(
			target_st,
			xf,
			(c[0] as Vector3) + jitter,
			float(c[1]),
			float(c[2]),
			float(c[3]) + rng.randf_range(-5.0, 5.0),
			float(c[4]) + rng.randf_range(-3.0, 3.0),
			float(c[5]) + rng.randf_range(-3.0, 3.0),
			canopy_center,
			int(c[6]),
			c[7] as Color,
			bool(c[9])
		)


static func spawn_zone_merged_trees(
	parent: Node3D,
	prefix: String,
	tree_instances: Array[Dictionary],
	mats: Dictionary,
	cast_shadows: bool = true
) -> void:
	var by_zone: Dictionary = {}
	for inst in tree_instances:
		var xf: Transform3D = inst["xf"] as Transform3D
		var zk: String = zone_key_for_pos(xf.origin)
		if not by_zone.has(zk):
			by_zone[zk] = []
		(by_zone[zk] as Array).append(inst)

	var zks: Array = by_zone.keys()
	zks.sort()
	for zk_var in zks:
		var zk: String = str(zk_var)
		var list: Array = by_zone[zk]
		var st_bark := SurfaceTool.new()
		st_bark.begin(Mesh.PRIMITIVE_TRIANGLES)
		var st_core := SurfaceTool.new()
		st_core.begin(Mesh.PRIMITIVE_TRIANGLES)
		var st_outer := SurfaceTool.new()
		st_outer.begin(Mesh.PRIMITIVE_TRIANGLES)

		for idx_i in list.size():
			var item: Dictionary = list[idx_i] as Dictionary
			var xf: Transform3D = item["xf"] as Transform3D
			var v_idx: int = int(item["variant"])
			var s_off: int = int(item.get("seed_off", idx_i))
			if cast_shadows:
				_append_tree_instance(st_bark, st_core, st_outer, xf, v_idx, s_off)
			else:
				_append_tree_instance(st_bark, st_outer, st_outer, xf, v_idx, s_off)

		var mi_bark := MeshInstance3D.new()
		mi_bark.name = "%s_%s_bark" % [prefix, zk]
		mi_bark.mesh = st_bark.commit()
		mi_bark.material_override = mats["bark"] as Material
		mi_bark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi_bark)

		if cast_shadows:
			var mi_core := MeshInstance3D.new()
			mi_core.name = "%s_%s_foliage_core" % [prefix, zk]
			mi_core.mesh = st_core.commit()
			mi_core.material_override = mats["foliage_atlas"] as Material
			mi_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			parent.add_child(mi_core)

		var mi_outer := MeshInstance3D.new()
		mi_outer.name = "%s_%s_foliage_outer" % [prefix, zk]
		mi_outer.mesh = st_outer.commit()
		mi_outer.material_override = mats["foliage_atlas"] as Material
		mi_outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi_outer)
