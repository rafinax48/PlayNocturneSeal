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
		fm.cull_mode = BaseMaterial3D.CULL_DISABLED
		fm.roughness = 0.88
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		mats[str(fs["key"])] = fm

	return mats


static func zone_key_for_pos(pos: Vector3) -> String:
	var row: String = "N" if pos.z < 1.0 else "S"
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
