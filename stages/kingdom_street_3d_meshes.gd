extends RefCounted
class_name KingdomStreet3DMeshes

# Procedural HD-2D 3D Street Prop Mesh & MultiMesh Builder (Tahap 16B)
# - Zero Blender dependency: pure SurfaceTool / ArrayMesh with 32 px/m UV (1 tile = 2.0 m)
# - TEXTURE_FILTER_NEAREST on all materials
# - Deterministic RNG (seed = 16042026)
# - Compact zone-based MultiMesh batching (AABB <= 14 m) to guarantee <= 6 static / <= 7 walk OmniLight3D per mesh

const STREET_TEX_DIR := "res://assets/textures/hd2d/street_3d/"
const PIXELS_PER_METER := 32.0
const TILE_METERS := 2.0 # 64px tile / 32 px/m = 2.0 m per UV repeat
const TREE_SEED := 16042026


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

	var iron := StandardMaterial3D.new()
	iron.albedo_texture = load_street_tex("street_iron_wrought.png")
	iron.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	iron.albedo_color = Color(0.92, 0.94, 1.0, 1.0)
	iron.metallic = 0.42
	iron.roughness = 0.56
	mats["iron"] = iron

	var brass := StandardMaterial3D.new()
	brass.albedo_texture = load_street_tex("street_brass_aged.png")
	brass.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	brass.albedo_color = Color(1.0, 0.96, 0.88, 1.0)
	brass.metallic = 0.48
	brass.roughness = 0.48
	mats["brass"] = brass

	var oak := StandardMaterial3D.new()
	oak.albedo_texture = load_street_tex("street_oak_planks.png")
	oak.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	oak.albedo_color = Color(1.0, 0.98, 0.95, 1.0)
	oak.roughness = 0.82
	mats["oak"] = oak

	var stone := StandardMaterial3D.new()
	stone.albedo_texture = load_street_tex("street_stone_plinth.png")
	stone.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	stone.albedo_color = Color(0.94, 0.95, 0.98, 1.0)
	stone.roughness = 0.84
	mats["stone"] = stone

	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.98, 0.72, 0.28, 1.0)
	glass.emission_enabled = true
	glass.emission = Color(1.0, 0.62, 0.18, 1.0)
	glass.emission_energy_multiplier = 1.05
	glass.roughness = 0.28
	mats["glass"] = glass

	var bark := StandardMaterial3D.new()
	bark.albedo_texture = load_street_tex("street_tree_bark.png")
	bark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	bark.albedo_color = Color(0.94, 0.92, 0.90, 1.0)
	bark.roughness = 0.90
	mats["bark"] = bark

	# 3 Nano Banana foliage cluster materials (alpha scissor, double-sided, distinct tier shading)
	var fol_specs: Array[Dictionary] = [
		{"key": "foliage_b", "file": "street_foliage_b.png", "col": Color(0.84, 0.89, 0.95, 1.0)},
		{"key": "foliage_a", "file": "street_foliage_a.png", "col": Color(0.94, 0.97, 1.0, 1.0)},
		{"key": "foliage_crown", "file": "street_foliage_crown.png", "col": Color(1.0, 1.02, 1.05, 1.0)},
	]
	for fs in fol_specs:
		var fm := StandardMaterial3D.new()
		fm.albedo_texture = load_street_tex(str(fs["file"]))
		fm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		fm.albedo_color = fs["col"] as Color
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		fm.alpha_scissor_threshold = 0.45
		fm.cull_mode = BaseMaterial3D.CULL_BACK
		fm.disable_receive_shadows = true
		fm.roughness = 0.88
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		mats[str(fs["key"])] = fm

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


static func spawn_zone_multimeshes(
	parent: Node3D,
	prefix: String,
	mesh_parts: Dictionary,
	mats: Dictionary,
	transforms: Array[Transform3D],
	no_shadow_keys: Array[String] = []
) -> void:
	if transforms.is_empty():
		return
	var by_zone: Dictionary = {}
	for xf in transforms:
		var zk: String = zone_key_for_pos(xf.origin)
		if not by_zone.has(zk):
			by_zone[zk] = []
		(by_zone[zk] as Array).append(xf)

	var zone_keys: Array = by_zone.keys()
	zone_keys.sort()
	for zk_var in zone_keys:
		var zk: String = str(zk_var)
		var z_xfs: Array = by_zone[zk]
		for part_key_var in mesh_parts.keys():
			var part_key: String = str(part_key_var)
			var mesh := mesh_parts[part_key] as Mesh
			if mesh == null:
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh
			mm.instance_count = z_xfs.size()
			for i in z_xfs.size():
				mm.set_instance_transform(i, z_xfs[i] as Transform3D)
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "%s_%s_%s" % [prefix, zk, part_key]
			mmi.multimesh = mm
			if mats.has(part_key):
				mmi.material_override = mats[part_key] as Material
			if part_key in no_shadow_keys:
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			parent.add_child(mmi)


# --- SurfaceTool Geometry Primitives (32 px/m UV mapped cleanly) ---

static func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, uva: Vector2, uvb: Vector2, uvc: Vector2, n: Vector3) -> void:
	# Godot 4 front faces use CLOCKWISE winding when viewed from +n:
	# (c - a).cross(b - a) points along +n when (a, b, c) is CW from +n.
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


static func add_box_st(st: SurfaceTool, size: Vector3, center: Vector3, rot_deg: Vector3 = Vector3.ZERO, uv_off: Vector2 = Vector2.ZERO) -> void:
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var basis := Basis.from_euler(Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z)))

	var faces: Array[Array] = [
		# [p0, p1, p2, p3, normal, u_len, v_len]
		# +Z front
		[Vector3(-hx, -hy, hz), Vector3(hx, -hy, hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz), Vector3(0, 0, 1), size.x, size.y],
		# -Z back
		[Vector3(hx, -hy, -hz), Vector3(-hx, -hy, -hz), Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz), Vector3(0, 0, -1), size.x, size.y],
		# +X right
		[Vector3(hx, -hy, hz), Vector3(hx, -hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, hz), Vector3(1, 0, 0), size.z, size.y],
		# -X left
		[Vector3(-hx, -hy, -hz), Vector3(-hx, -hy, hz), Vector3(-hx, hy, hz), Vector3(-hx, hy, -hz), Vector3(-1, 0, 0), size.z, size.y],
		# +Y top
		[Vector3(-hx, hy, hz), Vector3(hx, hy, hz), Vector3(hx, hy, -hz), Vector3(-hx, hy, -hz), Vector3(0, 1, 0), size.x, size.z],
		# -Y bottom
		[Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, -hy, hz), Vector3(-hx, -hy, hz), Vector3(0, -1, 0), size.x, size.z],
	]
	for f in faces:
		var p0: Vector3 = center + basis * (f[0] as Vector3)
		var p1: Vector3 = center + basis * (f[1] as Vector3)
		var p2: Vector3 = center + basis * (f[2] as Vector3)
		var p3: Vector3 = center + basis * (f[3] as Vector3)
		var n: Vector3 = (basis * (f[4] as Vector3)).normalized()
		var du: float = float(f[5]) / TILE_METERS
		var dv: float = float(f[6]) / TILE_METERS
		_add_quad(
			st, p0, p1, p2, p3,
			uv_off + Vector2(0.0, dv),
			uv_off + Vector2(du, dv),
			uv_off + Vector2(du, 0.0),
			uv_off + Vector2(0.0, 0.0),
			n
		)


static func add_frustum_st(
	st: SurfaceTool,
	r_bot: float,
	r_top: float,
	y_bot: float,
	y_top: float,
	sides: int = 8,
	offset_bot: Vector3 = Vector3.ZERO,
	offset_top: Vector3 = Vector3.ZERO,
	cap_top: bool = true,
	cap_bot: bool = false,
	angle_offset: float = 0.0
) -> void:
	var h: float = maxf(0.001, y_top - y_bot)
	var avg_circ: float = TAU * (r_bot + r_top) * 0.5
	var u_total: float = maxf(0.125, avg_circ / TILE_METERS)
	var v_total: float = h / TILE_METERS
	var c_bot := Vector3(offset_bot.x, y_bot + offset_bot.y, offset_bot.z)
	var c_top := Vector3(offset_top.x, y_top + offset_top.y, offset_top.z)

	for i in sides:
		var a0: float = angle_offset + float(i) / float(sides) * TAU
		var a1: float = angle_offset + float(i + 1) / float(sides) * TAU
		var p0: Vector3 = c_bot + Vector3(cos(a0) * r_bot, 0.0, sin(a0) * r_bot)
		var p1: Vector3 = c_bot + Vector3(cos(a1) * r_bot, 0.0, sin(a1) * r_bot)
		var p2: Vector3 = c_top + Vector3(cos(a1) * r_top, 0.0, sin(a1) * r_top)
		var p3: Vector3 = c_top + Vector3(cos(a0) * r_top, 0.0, sin(a0) * r_top)
		var mid_a: float = (a0 + a1) * 0.5
		var rad_out := Vector3(cos(mid_a), 0.0, sin(mid_a))
		var edge_a := p1 - p0
		var edge_b := p3 - p0
		var n: Vector3 = edge_a.cross(edge_b).normalized()
		if n.length_squared() < 0.001:
			n = rad_out
		elif n.dot(rad_out) < 0.0:
			n = -n
		var u0: float = float(i) / float(sides) * u_total
		var u1: float = float(i + 1) / float(sides) * u_total
		_add_quad(st, p0, p1, p2, p3, Vector2(u0, v_total), Vector2(u1, v_total), Vector2(u1, 0.0), Vector2(u0, 0.0), n)

		if cap_top and r_top > 0.004:
			_add_tri(
				st, c_top, p3, p2,
				Vector2(0.25, 0.25),
				Vector2(0.25 + cos(a0) * r_top / TILE_METERS, 0.25 + sin(a0) * r_top / TILE_METERS),
				Vector2(0.25 + cos(a1) * r_top / TILE_METERS, 0.25 + sin(a1) * r_top / TILE_METERS),
				Vector3.UP
			)

		if cap_bot and r_bot > 0.004:
			_add_tri(
				st, c_bot, p1, p0,
				Vector2(0.25, 0.25),
				Vector2(0.25 + cos(a1) * r_bot / TILE_METERS, 0.25 + sin(a1) * r_bot / TILE_METERS),
				Vector2(0.25 + cos(a0) * r_bot / TILE_METERS, 0.25 + sin(a0) * r_bot / TILE_METERS),
				Vector3.DOWN
			)


# ==============================================================================
# PILOT 1: 3D GOTHIC WROUGHT-IRON STREETLAMP (~168 tris, height = 2.94 m)
# ==============================================================================
static func build_streetlamp_parts() -> Dictionary:
	var st_stone := SurfaceTool.new()
	st_stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_iron := SurfaceTool.new()
	st_iron.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_brass := SurfaceTool.new()
	st_brass.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_glass := SurfaceTool.new()
	st_glass.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 1. Chamfered octagonal stone plinth (0.00 -> 0.42 m)
	add_frustum_st(st_stone, 0.24, 0.21, 0.00, 0.14, 8, Vector3.ZERO, Vector3.ZERO, true, false, PI * 0.125)
	add_frustum_st(st_stone, 0.20, 0.16, 0.14, 0.38, 8, Vector3.ZERO, Vector3.ZERO, true, false, PI * 0.125)
	add_frustum_st(st_stone, 0.17, 0.12, 0.38, 0.44, 8, Vector3.ZERO, Vector3.ZERO, true, false, PI * 0.125)

	# 2. Wrought-iron base flange + tapered octagonal shaft (0.44 -> 2.16 m)
	add_frustum_st(st_iron, 0.125, 0.088, 0.44, 0.62, 8, Vector3.ZERO, Vector3.ZERO, true, false, PI * 0.125)
	add_frustum_st(st_iron, 0.072, 0.052, 0.62, 2.12, 8, Vector3.ZERO, Vector3.ZERO, true, false, PI * 0.125)

	# Decorative iron ladder-rest crossbar & twin inward-braced scroll brackets (y = 1.86..2.02 m)
	add_box_st(st_iron, Vector3(0.48, 0.045, 0.045), Vector3(0.0, 1.98, 0.0))
	add_box_st(st_iron, Vector3(0.038, 0.22, 0.038), Vector3(-0.11, 1.89, 0.0), Vector3(0.0, 0.0, 36.0))
	add_box_st(st_iron, Vector3(0.038, 0.22, 0.038), Vector3(0.11, 1.89, 0.0), Vector3(0.0, 0.0, -36.0))

	# Lantern cradle base & 4 flared wrought-iron corner ribs (y = 2.12 -> 2.60 m)
	add_frustum_st(st_iron, 0.075, 0.17, 2.10, 2.20, 4, Vector3.ZERO, Vector3.ZERO, true, true, PI * 0.25)
	var rib_angles: Array[float] = [PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]
	for ang in rib_angles:
		var bot_off := Vector3(cos(ang) * 0.145, 0.0, sin(ang) * 0.145)
		var top_off := Vector3(cos(ang) * 0.195, 0.0, sin(ang) * 0.195)
		add_frustum_st(st_iron, 0.022, 0.020, 2.20, 2.60, 4, bot_off, top_off, false, false, 0.0)

	# Stepped pyramidal wrought-iron lantern hood + spire finial (y = 2.60 -> 2.94 m)
	add_frustum_st(st_iron, 0.27, 0.23, 2.58, 2.64, 4, Vector3.ZERO, Vector3.ZERO, true, true, PI * 0.25)
	add_frustum_st(st_iron, 0.22, 0.045, 2.64, 2.82, 4, Vector3.ZERO, Vector3.ZERO, true, false, PI * 0.25)
	add_frustum_st(st_iron, 0.032, 0.008, 2.82, 2.96, 4, Vector3.ZERO, Vector3.ZERO, true, false, PI * 0.25)

	# 3. Aged brass rings & finial accent
	add_frustum_st(st_brass, 0.092, 0.088, 1.12, 1.18, 8, Vector3.ZERO, Vector3.ZERO, true, true, PI * 0.125)
	add_frustum_st(st_brass, 0.082, 0.086, 2.04, 2.11, 8, Vector3.ZERO, Vector3.ZERO, true, true, PI * 0.125)
	add_box_st(st_brass, Vector3(0.06, 0.06, 0.06), Vector3(-0.24, 1.98, 0.0))
	add_box_st(st_brass, Vector3(0.06, 0.06, 0.06), Vector3(0.24, 1.98, 0.0))
	add_frustum_st(st_brass, 0.052, 0.032, 2.80, 2.86, 6, Vector3.ZERO, Vector3.ZERO, true, true, 0.0)

	# 4. Warm amber glowing glass prism inside the lantern cage (y = 2.21 -> 2.58 m)
	add_frustum_st(st_glass, 0.115, 0.155, 2.21, 2.58, 4, Vector3.ZERO, Vector3.ZERO, true, true, PI * 0.25)

	return {
		"stone": st_stone.commit(),
		"iron": st_iron.commit(),
		"brass": st_brass.commit(),
		"glass": st_glass.commit(),
	}


# ==============================================================================
# PILOT 2: 3D WROUGHT-IRON & OAK PLAZA BENCH (~124 tris, 1.90 x 0.86 x 0.68 m)
# Local front faces +Z (backrest on -Z side)
# ==============================================================================
static func build_bench_parts() -> Dictionary:
	var st_stone := SurfaceTool.new()
	st_stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_iron := SurfaceTool.new()
	st_iron.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_oak := SurfaceTool.new()
	st_oak.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_brass := SurfaceTool.new()
	st_brass.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 1. Carved stone foot pads anchoring the 4 iron feet
	for sx in [-0.76, 0.76]:
		for sz in [-0.24, 0.22]:
			add_box_st(st_stone, Vector3(0.14, 0.06, 0.14), Vector3(sx, 0.03, sz))

	# 2. Wrought-iron end frames (left & right) + central under-seat spine
	for sx in [-0.76, 0.76]:
		# Front & rear legs
		add_box_st(st_iron, Vector3(0.065, 0.42, 0.065), Vector3(sx, 0.25, 0.21))
		add_box_st(st_iron, Vector3(0.065, 0.42, 0.065), Vector3(sx, 0.25, -0.22))
		# Lower stretcher & seat frame rail
		add_box_st(st_iron, Vector3(0.055, 0.055, 0.46), Vector3(sx, 0.17, -0.005))
		add_box_st(st_iron, Vector3(0.065, 0.06, 0.54), Vector3(sx, 0.43, -0.005))
		# Diagonal cast-iron brace inside leg frame
		add_box_st(st_iron, Vector3(0.04, 0.32, 0.04), Vector3(sx, 0.30, 0.0), Vector3(44.0, 0.0, 0.0))
		# Angled backrest stile (-12 deg backward)
		add_box_st(st_iron, Vector3(0.06, 0.48, 0.055), Vector3(sx, 0.65, -0.265), Vector3(-12.0, 0.0, 0.0))
		# Raised scrolled armrest + front vertical support
		add_box_st(st_iron, Vector3(0.06, 0.19, 0.055), Vector3(sx, 0.53, 0.21))
		add_box_st(st_iron, Vector3(0.075, 0.055, 0.50), Vector3(sx, 0.635, -0.02))

	# Central iron under-seat & backrest strap + longitudinal lower tie rod
	add_box_st(st_iron, Vector3(0.055, 0.055, 0.48), Vector3(0.0, 0.42, -0.01))
	add_box_st(st_iron, Vector3(0.05, 0.44, 0.045), Vector3(0.0, 0.64, -0.26), Vector3(-12.0, 0.0, 0.0))
	add_box_st(st_iron, Vector3(1.54, 0.045, 0.045), Vector3(0.0, 0.20, -0.14))

	# 3. Three bevel-spaced medieval oak seat planks (y ~ 0.47 m)
	var seat_zs: Array[float] = [0.18, 0.015, -0.15]
	for i in seat_zs.size():
		add_box_st(
			st_oak,
			Vector3(1.90, 0.052, 0.145),
			Vector3(0.0, 0.475 - float(i) * 0.006, seat_zs[i]),
			Vector3(-3.0, 0.0, 0.0),
			Vector2(0.0, float(i) * 0.25)
		)

	# 4. Two angled medieval oak backrest planks (y = 0.65 & 0.81 m, tilted -12 deg)
	add_box_st(st_oak, Vector3(1.90, 0.13, 0.048), Vector3(0.0, 0.65, -0.245), Vector3(-12.0, 0.0, 0.0), Vector2(0.12, 0.0))
	add_box_st(st_oak, Vector3(1.90, 0.135, 0.048), Vector3(0.0, 0.81, -0.28), Vector3(-12.0, 0.0, 0.0), Vector2(0.36, 0.25))

	# 5. Aged brass rivet studs & armrest front finials
	for sx in [-0.76, 0.76]:
		add_box_st(st_brass, Vector3(0.085, 0.07, 0.07), Vector3(sx, 0.638, 0.235))
		add_box_st(st_brass, Vector3(0.05, 0.04, 0.055), Vector3(sx, 0.81, -0.255))
		add_box_st(st_brass, Vector3(0.05, 0.04, 0.055), Vector3(sx, 0.65, -0.22))

	return {
		"stone": st_stone.commit(),
		"iron": st_iron.commit(),
		"oak": st_oak.commit(),
		"brass": st_brass.commit(),
	}


# ==============================================================================
# PILOT 3: 3D MULTI-TIER NIGHT OAK TREES (2 Trunk Variants x 3 Vertical Foliage Tiers)
# - Uses transferred canopy-dome normals so overlapping foliage cards shade as ONE lush 3D volume (zero flat card-fan seams!)
# - 24-26 multi-pitch foliage cards across 3 vertical tiers using 3 Nano Banana foliage clusters (b / a / crown)
# - Deterministic RNG anchored to TREE_SEED (16042026)
# ==============================================================================
static func _add_limb_st(st: SurfaceTool, p_start: Vector3, p_end: Vector3, r_start: float, r_end: float, sides: int = 6) -> void:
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

	for i in sides:
		var a0: float = float(i) / float(sides) * TAU
		var a1: float = float(i + 1) / float(sides) * TAU
		var d0: Vector3 = axis_x * cos(a0) + axis_z * sin(a0)
		var d1: Vector3 = axis_x * cos(a1) + axis_z * sin(a1)
		var q0: Vector3 = p_start + d0 * r_start
		var q1: Vector3 = p_start + d1 * r_start
		var q2: Vector3 = p_end + d1 * r_end
		var q3: Vector3 = p_end + d0 * r_end
		var n: Vector3 = (d0 + d1).normalized()
		var u0: float = float(i) / float(sides) * u_total
		var u1: float = float(i + 1) / float(sides) * u_total
		_add_quad(st, q0, q1, q2, q3, Vector2(u0, v_total), Vector2(u1, v_total), Vector2(u1, 0.0), Vector2(u0, 0.0), n)


static func _add_trunk_loft_st(st: SurfaceTool, rings: Array[Array], sides: int = 8) -> void:
	# Continuous multi-ring loft: rings[k] = [center: Vector3, radius: float] — zero seam cracks at bends!
	var v_accum: float = 0.0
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
			var p0: Vector3 = c0 + Vector3(cos(a0) * rad0, 0.0, sin(a0) * rad0)
			var p1: Vector3 = c0 + Vector3(cos(a1) * rad0, 0.0, sin(a1) * rad0)
			var p2: Vector3 = c1 + Vector3(cos(a1) * rad1, 0.0, sin(a1) * rad1)
			var p3: Vector3 = c1 + Vector3(cos(a0) * rad1, 0.0, sin(a0) * rad1)
			var mid_a: float = (a0 + a1) * 0.5
			var n := Vector3(cos(mid_a), 0.08, sin(mid_a)).normalized()
			var u0: float = float(i) / float(sides) * u_total
			var u1: float = float(i + 1) / float(sides) * u_total
			_add_quad(st, p0, p1, p2, p3, Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1), n)


static func _add_foliage_card(
	st: SurfaceTool,
	center: Vector3,
	width: float,
	height: float,
	yaw_rad: float,
	pitch_rad: float,
	roll_rad: float,
	canopy_center: Vector3,
	flip_u: bool = false
) -> void:
	var basis := Basis.from_euler(Vector3(pitch_rad, yaw_rad, roll_rad))
	var hw: float = width * 0.5
	var hh: float = height * 0.5
	var p0: Vector3 = center + basis * Vector3(-hw, -hh, 0.0)
	var p1: Vector3 = center + basis * Vector3(hw, -hh, 0.0)
	var p2: Vector3 = center + basis * Vector3(hw, hh, 0.0)
	var p3: Vector3 = center + basis * Vector3(-hw, hh, 0.0)

	# Spherical dome-transferred normals with upward moonlit bias
	# Emitting explicit front & back faces (with CULL_BACK) preserves the SAME dome normal on BOTH sides -> ZERO black backface slashes!
	var n0: Vector3 = ((p0 - canopy_center).normalized() + Vector3(0.0, 0.45, 0.0)).normalized()
	var n1: Vector3 = ((p1 - canopy_center).normalized() + Vector3(0.0, 0.45, 0.0)).normalized()
	var n2: Vector3 = ((p2 - canopy_center).normalized() + Vector3(0.0, 0.45, 0.0)).normalized()
	var n3: Vector3 = ((p3 - canopy_center).normalized() + Vector3(0.0, 0.45, 0.0)).normalized()

	var u_left: float = 1.0 if flip_u else 0.0
	var u_right: float = 0.0 if flip_u else 1.0
	var uv0 := Vector2(u_left, 1.0)
	var uv1 := Vector2(u_right, 1.0)
	var uv2 := Vector2(u_right, 0.0)
	var uv3 := Vector2(u_left, 0.0)

	# Front face (CW)
	st.set_normal(n0); st.set_uv(uv0); st.add_vertex(p0)
	st.set_normal(n3); st.set_uv(uv3); st.add_vertex(p3)
	st.set_normal(n2); st.set_uv(uv2); st.add_vertex(p2)

	st.set_normal(n0); st.set_uv(uv0); st.add_vertex(p0)
	st.set_normal(n2); st.set_uv(uv2); st.add_vertex(p2)
	st.set_normal(n1); st.set_uv(uv1); st.add_vertex(p1)

	# Back face (opposite winding, SAME upward canopy dome normal -> zero dark backface inversion!)
	st.set_normal(n0); st.set_uv(uv0); st.add_vertex(p0)
	st.set_normal(n2); st.set_uv(uv2); st.add_vertex(p2)
	st.set_normal(n3); st.set_uv(uv3); st.add_vertex(p3)

	st.set_normal(n0); st.set_uv(uv0); st.add_vertex(p0)
	st.set_normal(n1); st.set_uv(uv1); st.add_vertex(p1)
	st.set_normal(n2); st.set_uv(uv2); st.add_vertex(p2)


static func build_tree_variant_parts(variant_idx: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = TREE_SEED + variant_idx * 997

	var st_bark := SurfaceTool.new()
	st_bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_fol_b := SurfaceTool.new()
	st_fol_b.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_fol_a := SurfaceTool.new()
	st_fol_a.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_fol_crown := SurfaceTool.new()
	st_fol_crown.begin(Mesh.PRIMITIVE_TRIANGLES)

	var canopy_center := Vector3(0.0, 2.75, 0.0)
	var bough_tips: Array[Vector3] = []

	if variant_idx == 0:
		# VARIANT A: Sturdy ancient forked night-oak (continuous seamless loft + organic flared roots + 4 spreading limbs)
		var p_fork := Vector3(0.02, 2.28, 0.02)
		_add_trunk_loft_st(st_bark, [
			[Vector3(0.0, 0.0, 0.0), 0.44],
			[Vector3(-0.02, 0.36, 0.02), 0.33],
			[Vector3(-0.06, 0.92, 0.04), 0.27],
			[Vector3(0.04, 1.65, -0.02), 0.22],
			[p_fork, 0.17],
		], 8)

		# 4 grounded gnarled root knuckles hugging the trunk base
		for ri in 4:
			var ra: float = float(ri) * (TAU * 0.25) + 0.42
			var r_end := Vector3(cos(ra) * 0.56, -0.02, sin(ra) * 0.56)
			var r_mid := Vector3(cos(ra) * 0.34, 0.16, sin(ra) * 0.34)
			var r_top := Vector3(cos(ra) * 0.16, 0.46, sin(ra) * 0.16)
			_add_limb_st(st_bark, r_end, r_mid, 0.095, 0.12, 5)
			_add_limb_st(st_bark, r_mid, r_top, 0.12, 0.15, 5)

		# 4 thick primary limbs reaching outward into canopy tiers
		var limbs: Array[Array] = [
			[Vector3(-0.02, 1.78, 0.04), Vector3(-1.18, 2.52, 0.42), 0.15, 0.075],
			[Vector3(0.04, 1.88, -0.02), Vector3(1.16, 2.66, 0.34), 0.15, 0.075],
			[Vector3(0.02, 2.02, -0.04), Vector3(-0.48, 2.94, -0.96), 0.14, 0.07],
			[Vector3(0.03, 2.12, 0.04), Vector3(0.62, 3.06, -0.82), 0.13, 0.065],
			[p_fork, Vector3(-0.14, 3.42, 0.18), 0.13, 0.06],
			[Vector3(-0.62, 2.18, 0.22), Vector3(-0.98, 2.26, -0.46), 0.09, 0.045],
			[Vector3(0.60, 2.28, 0.18), Vector3(1.06, 2.38, -0.38), 0.09, 0.045],
		]
		for lm in limbs:
			_add_limb_st(st_bark, lm[0] as Vector3, lm[1] as Vector3, float(lm[2]), float(lm[3]), 5)
			bough_tips.append(lm[1] as Vector3)
	else:
		# VARIANT B: Wind-swept asymmetric leaning night-oak (continuous seamless S-curve loft + wide reaching side bough)
		canopy_center = Vector3(0.18, 2.68, 0.02)
		var p_fork := Vector3(0.14, 2.22, 0.04)
		_add_trunk_loft_st(st_bark, [
			[Vector3(0.0, 0.0, 0.0), 0.45],
			[Vector3(0.08, 0.34, 0.02), 0.34],
			[Vector3(0.18, 0.86, 0.05), 0.27],
			[Vector3(0.26, 1.56, -0.03), 0.21],
			[p_fork, 0.16],
		], 8)

		# 3 asymmetric grounded root knuckles
		for ra in [0.18, 2.25, 4.35]:
			var r_end := Vector3(cos(ra) * 0.58, -0.02, sin(ra) * 0.52)
			var r_mid := Vector3(cos(ra) * 0.35 + 0.04, 0.18, sin(ra) * 0.33)
			var r_top := Vector3(cos(ra) * 0.17 + 0.06, 0.48, sin(ra) * 0.15)
			_add_limb_st(st_bark, r_end, r_mid, 0.10, 0.13, 5)
			_add_limb_st(st_bark, r_mid, r_top, 0.13, 0.15, 5)

		var limbs_b: Array[Array] = [
			[Vector3(0.22, 1.58, 0.02), Vector3(1.04, 2.34, 0.34), 0.15, 0.07],
			[Vector3(0.16, 1.82, 0.04), Vector3(-0.92, 2.58, 0.38), 0.14, 0.068],
			[Vector3(0.18, 1.98, -0.04), Vector3(0.62, 2.86, -0.80), 0.13, 0.065],
			[Vector3(0.10, 2.08, -0.03), Vector3(-0.62, 2.94, -0.72), 0.13, 0.062],
			[p_fork, Vector3(0.20, 3.28, 0.10), 0.12, 0.058],
			[Vector3(0.72, 1.98, 0.20), Vector3(0.96, 2.18, -0.36), 0.085, 0.042],
		]
		for lm in limbs_b:
			_add_limb_st(st_bark, lm[0] as Vector3, lm[1] as Vector3, float(lm[2]), float(lm[3]), 5)
			bough_tips.append(lm[1] as Vector3)

	# --- 3 VERTICAL TIERS OF ORGANIC CLUSTERED FOLIAGE VOLUMES (25 cards total, NO flat radial star!) ---
	# Tier 1: Lower outer boughs (y = 2.08..2.64 m, r = 0.92..1.38 m) -> street_foliage_b (branching boughs)
	# 9 dome-pitched cards arranged in staggered asymmetric lobes around the lower skirt
	var t1_count: int = 9
	for i in t1_count:
		var ang: float = float(i) / float(t1_count) * TAU + rng.randf_range(-0.18, 0.18)
		var rad: float = rng.randf_range(0.88, 1.32)
		var cy: float = 2.24 + rng.randf_range(-0.14, 0.30) + (0.14 if (i % 2 == 0) else -0.06)
		var pos := Vector3(canopy_center.x * 0.6 + cos(ang) * rad, cy, canopy_center.z + sin(ang) * rad)
		# Face outward with gentle upward dome tilt (22..36 deg) + organic roll so it reads as solid lush boughs
		var out_yaw: float = atan2(pos.x - canopy_center.x, pos.z - canopy_center.z) + rng.randf_range(-0.38, 0.38)
		var pitch: float = deg_to_rad(rng.randf_range(-34.0, -18.0))
		var roll: float = deg_to_rad(rng.randf_range(-14.0, 14.0))
		var cw: float = rng.randf_range(1.48, 1.82)
		var ch: float = rng.randf_range(1.18, 1.46)
		_add_foliage_card(st_fol_b, pos, cw, ch, out_yaw, pitch, roll, canopy_center, (i % 2) == 1)

	# Tier 2: Mid rounded dome lobes (y = 2.68..3.36 m, r = 0.52..1.02 m) -> street_foliage_a (lush rounded puffs)
	# 10 overlapping paired dome cards (outer face + cross-angle volume partner so zero edge-on gaps from ANY camera angle!)
	var t2_count: int = 10
	for i in t2_count:
		var ang: float = float(i) / float(t2_count) * TAU + 0.28 + rng.randf_range(-0.16, 0.16)
		var rad: float = rng.randf_range(0.50, 0.98)
		var cy: float = 2.94 + rng.randf_range(-0.22, 0.34)
		var pos := Vector3(canopy_center.x + cos(ang) * rad, cy, canopy_center.z + sin(ang) * rad)
		# Mix outward-facing and camera-friendly tangential angles so silhouette stays dense & spherical
		var base_yaw: float = atan2(pos.x - canopy_center.x, pos.z - canopy_center.z)
		var yaw_off: float = rng.randf_range(-0.45, 0.45) if (i % 2 == 0) else rng.randf_range(0.55, 0.95) * (1.0 if (i % 4 == 1) else -1.0)
		var pitch: float = deg_to_rad(rng.randf_range(-40.0, -16.0))
		var roll: float = deg_to_rad(rng.randf_range(-16.0, 16.0))
		var cw: float = rng.randf_range(1.52, 1.88)
		var ch: float = rng.randf_range(1.32, 1.62)
		_add_foliage_card(st_fol_a, pos, cw, ch, base_yaw + yaw_off, pitch, roll, canopy_center, (i % 2) == 0)

	# Tier 3: Upper moonlit crown tuft (y = 3.42..4.05 m, r = 0.14..0.58 m) -> street_foliage_crown
	# 6 rounded crown puffs pitched softly toward the sky dome (no edge-on knife slices!)
	var t3_specs: Array[Array] = [
		[Vector3(0.00, 3.84, 0.12), 1.66, 1.38, 0.05, -26.0, 4.0],
		[Vector3(-0.46, 3.56, 0.34), 1.48, 1.26, -0.45, -30.0, -8.0],
		[Vector3(0.48, 3.60, 0.28), 1.50, 1.28, 0.48, -28.0, 10.0],
		[Vector3(-0.34, 3.64, -0.42), 1.46, 1.26, -2.55, -32.0, 6.0],
		[Vector3(0.38, 3.58, -0.38), 1.44, 1.24, 2.58, -30.0, -6.0],
		[Vector3(0.04, 3.92, -0.04), 1.52, 1.30, 0.12, -52.0, -4.0],
	]
	for idx_c in t3_specs.size():
		var sp: Array = t3_specs[idx_c]
		var off: Vector3 = sp[0] as Vector3
		var cpos := Vector3(canopy_center.x + off.x + rng.randf_range(-0.08, 0.08), off.y + rng.randf_range(-0.06, 0.08), canopy_center.z + off.z)
		_add_foliage_card(
			st_fol_crown,
			cpos,
			float(sp[1]),
			float(sp[2]),
			float(sp[3]) + rng.randf_range(-0.15, 0.15),
			deg_to_rad(float(sp[4])),
			deg_to_rad(float(sp[5])),
			canopy_center,
			(idx_c % 2) == 1
		)

	return {
		"bark": st_bark.commit(),
		"foliage_b": st_fol_b.commit(),
		"foliage_a": st_fol_a.commit(),
		"foliage_crown": st_fol_crown.commit(),
	}
