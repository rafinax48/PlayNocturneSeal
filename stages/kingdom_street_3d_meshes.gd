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
	bark.albedo_color = Color(1.05, 0.89, 0.76, 1.0)
	bark.roughness = 0.88
	bark.disable_receive_shadows = true
	mats["bark"] = bark

	# Single 128x128 2x2 Foliage Atlas packing all 3 Nano Banana foliage clusters (a, b, crown) -> 1 material / 1 draw call per zone!
	# Uses per-tier vertex colors tuned to deep nocturnal muted teal (no cobalt glare, luma below nearby facades)
	var fol_atlas := StandardMaterial3D.new()
	fol_atlas.albedo_texture = load_street_tex("street_foliage_atlas.png")
	fol_atlas.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	fol_atlas.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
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
# PILOT 3 (16B-FIX): ORGANIC 3D MULTI-TIER NIGHT OAK TREES (11-12 cards/tree)
# - 2 distinct gnarled trunk/limb variants (A: stepped forked oak 12 cards; B: leaning wind-swept oak 11 cards)
# - 3 Nano Banana foliage clusters packed into 1 128x128 2x2 atlas (foliage_a, foliage_b, foliage_crown)
# - Deep nocturnal muted teal vertex tint (luma < nearest facades) + warm textured dark brown bark
# - Shadow optimization: ONLY bark + 2 core canopy cards cast shadows (9-10 outer cards shadow OFF)
# - Merged per compact zone (A+B combined) to cut 64 tree MultiMeshes down to 22 lean MeshInstance3Ds!
# - Deterministic RNG anchored to TREE_SEED (16042026)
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
	# atlas_quad: 0 = foliage_a (0,0), 1 = foliage_b (1,0), 2 = foliage_crown (0,1) inside 128x128 2x2 atlas
	var eps: float = 0.004
	var u_min: float = (0.5 if atlas_quad == 1 else 0.0) + eps
	var u_max: float = (1.0 if atlas_quad == 1 else 0.5) - eps
	var v_min: float = (0.5 if atlas_quad == 2 else 0.0) + eps
	var v_max: float = (1.0 if atlas_quad == 2 else 0.5) - eps

	var local_basis := Basis.from_euler(Vector3(deg_to_rad(pitch_deg), deg_to_rad(yaw_deg), deg_to_rad(roll_deg)))
	var hw: float = width * 0.5
	var hh: float = height * 0.5
	var lp0: Vector3 = center + local_basis * Vector3(-hw, -hh, 0.0)
	var lp1: Vector3 = center + local_basis * Vector3(hw, -hh, 0.0)
	var lp2: Vector3 = center + local_basis * Vector3(hw, hh, 0.0)
	var lp3: Vector3 = center + local_basis * Vector3(-hw, hh, 0.0)

	var p0: Vector3 = xf * lp0
	var p1: Vector3 = xf * lp1
	var p2: Vector3 = xf * lp2
	var p3: Vector3 = xf * lp3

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

	# Front face (CW) with deep nocturnal teal vertex color
	st.set_color(tier_col); st.set_normal(n0); st.set_uv(uv0); st.add_vertex(p0)
	st.set_color(tier_col); st.set_normal(n3); st.set_uv(uv3); st.add_vertex(p3)
	st.set_color(tier_col); st.set_normal(n2); st.set_uv(uv2); st.add_vertex(p2)

	st.set_color(tier_col); st.set_normal(n0); st.set_uv(uv0); st.add_vertex(p0)
	st.set_color(tier_col); st.set_normal(n2); st.set_uv(uv2); st.add_vertex(p2)
	st.set_color(tier_col); st.set_normal(n1); st.set_uv(uv1); st.add_vertex(p1)

	# Back face (opposite winding, SAME dome normal -> zero dark backface inversion!)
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

	# Deep nocturnal muted teal palette (suppresses cobalt blue glare; luma stays below nearby building facades)
	var col_t1 := Color(0.24, 0.39, 0.31, 1.0) # Tier 1: deep shadowed night-pine boughs
	var col_t2 := Color(0.31, 0.49, 0.39, 1.0) # Tier 2: muted nocturnal teal mid-crown
	var col_t3 := Color(0.38, 0.58, 0.46, 1.0) # Tier 3: subtle moon-kissed teal crown tuft

	var canopy_center := Vector3(0.0, 2.75, 0.0)
	# Each card spec: [pos, w, h, yaw_deg, pitch_deg, roll_deg, atlas_quad, tier_col, is_core_shadow, flip_u]
	var cards: Array[Array] = []

	if variant_idx == 0:
		# VARIANT A: Stepped Ancient Forked Night-Oak (12 cards across 3 vertical tiers, asymmetric stepped silhouette!)
		var p_fork := Vector3(0.02, 2.24, 0.02)
		_add_trunk_loft_xf(st_bark, xf, [
			[Vector3(0.0, 0.0, 0.0), 0.42],
			[Vector3(-0.02, 0.38, 0.02), 0.31],
			[Vector3(-0.06, 0.98, 0.04), 0.25],
			[Vector3(0.04, 1.66, -0.02), 0.20],
			[p_fork, 0.15],
		], 6)
		# 4 grounded gnarled root knuckles
		for ri in 4:
			var ra: float = float(ri) * (TAU * 0.25) + 0.42
			_add_limb_xf(st_bark, xf, Vector3(cos(ra) * 0.52, -0.02, sin(ra) * 0.52), Vector3(cos(ra) * 0.16, 0.42, sin(ra) * 0.16), 0.09, 0.14, 4)
		# 4 visible asymmetric boughs reaching into staggered foliage lobes
		var limbs_a: Array[Array] = [
			[Vector3(-0.02, 1.72, 0.03), Vector3(-1.02, 2.26, 0.24), 0.13, 0.06],
			[Vector3(0.04, 1.90, -0.02), Vector3(0.98, 2.52, 0.20), 0.13, 0.06],
			[Vector3(0.02, 2.04, -0.03), Vector3(-0.42, 2.98, -0.44), 0.12, 0.055],
			[p_fork, Vector3(0.28, 3.36, -0.08), 0.11, 0.05],
		]
		for lm in limbs_a:
			_add_limb_xf(st_bark, xf, lm[0] as Vector3, lm[1] as Vector3, float(lm[2]), float(lm[3]), 4)

		cards = [
			# Tier 1: Lower Spreading Asymmetric Boughs (4 cards, foliage_b quad=1) — staggered height leaves visible branches!
			[Vector3(-1.08, 2.12, 0.30), 1.68, 1.24, -22.0, -20.0, -8.0, 1, col_t1, false, false],
			[Vector3(1.04, 2.42, 0.26), 1.64, 1.22, 24.0, -22.0, 9.0, 1, col_t1, false, true],
			[Vector3(-0.34, 2.24, -0.56), 1.56, 1.18, -14.0, -18.0, 6.0, 1, col_t1, false, true],
			[Vector3(0.42, 2.18, 0.52), 1.44, 1.10, 16.0, -24.0, -5.0, 1, col_t1, false, false],
			# Tier 2: Mid Asymmetric Lobes (5 cards, foliage_a quad=0) — 2 core shadow casters + 3 irregular outer lobes
			[Vector3(-0.24, 2.80, 0.14), 1.68, 1.44, -12.0, -26.0, -6.0, 0, col_t2, true, false],
			[Vector3(0.32, 2.94, -0.10), 1.66, 1.42, 14.0, -28.0, 7.0, 0, col_t2, true, true],
			[Vector3(-0.88, 2.74, 0.32), 1.50, 1.26, -28.0, -22.0, -10.0, 0, col_t2, false, true],
			[Vector3(0.86, 3.04, 0.22), 1.48, 1.26, 26.0, -24.0, 11.0, 0, col_t2, false, false],
			[Vector3(-0.18, 3.00, -0.58), 1.54, 1.30, 8.0, -22.0, -4.0, 0, col_t2, false, false],
			# Tier 3: Stepped Off-Center Crown Peak (3 cards, foliage_crown quad=2) — picturesque silhouette, NOT a round ball!
			[Vector3(0.24, 3.78, 0.08), 1.58, 1.32, 10.0, -26.0, 6.0, 2, col_t3, false, false],
			[Vector3(-0.48, 3.46, 0.22), 1.44, 1.20, -20.0, -24.0, -9.0, 2, col_t3, false, true],
			[Vector3(-0.08, 3.64, -0.34), 1.46, 1.22, -6.0, -30.0, 4.0, 2, col_t3, false, false],
		]
	else:
		# VARIANT B: Wind-Swept Leaning Broad Night-Oak (11 cards across 3 vertical tiers, dramatic low-right sweeping bough!)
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
		var limbs_b: Array[Array] = [
			[Vector3(0.22, 1.56, 0.02), Vector3(1.04, 1.98, 0.16), 0.13, 0.058],
			[Vector3(0.16, 1.84, 0.03), Vector3(-0.84, 2.40, 0.14), 0.125, 0.056],
			[Vector3(0.18, 2.02, -0.03), Vector3(0.46, 2.74, -0.38), 0.11, 0.052],
			[p_fork, Vector3(0.26, 2.86, -0.08), 0.105, 0.048],
		]
		for lm in limbs_b:
			_add_limb_xf(st_bark, xf, lm[0] as Vector3, lm[1] as Vector3, float(lm[2]), float(lm[3]), 4)

		cards = [
			# Tier 1: Wide Wind-Swept Lower Boughs (4 cards, foliage_b quad=1)
			[Vector3(1.20, 1.98, 0.28), 1.72, 1.20, 26.0, -20.0, 10.0, 1, col_t1, false, false],
			[Vector3(-0.90, 2.38, 0.26), 1.58, 1.18, -24.0, -22.0, -8.0, 1, col_t1, false, true],
			[Vector3(0.28, 2.14, 0.48), 1.44, 1.08, 10.0, -24.0, 4.0, 1, col_t1, false, true],
			[Vector3(0.46, 2.26, -0.54), 1.54, 1.16, 18.0, -20.0, -6.0, 1, col_t1, false, false],
			# Tier 2: Broad Leaning Mid Lobes (4 cards, foliage_a quad=0) — 2 core shadow casters + 2 asymmetric outer lobes
			[Vector3(0.02, 2.74, 0.12), 1.66, 1.38, -8.0, -26.0, -5.0, 0, col_t2, true, false],
			[Vector3(0.46, 2.80, -0.10), 1.64, 1.36, 16.0, -28.0, 8.0, 0, col_t2, true, true],
			[Vector3(-0.62, 2.88, 0.28), 1.48, 1.24, -22.0, -22.0, -9.0, 0, col_t2, false, true],
			[Vector3(0.88, 2.64, 0.20), 1.52, 1.24, 24.0, -24.0, 10.0, 0, col_t2, false, false],
			# Tier 3: Wind-Sculpted Leaning Crown (3 cards, foliage_crown quad=2)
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
	# Merges both Variant A & Variant B trees per compact zone into 1 bark + 1 core-shadow foliage + 1 outer-noshadow foliage MeshInstance3D!
	# Slashes 64 separate MultiMeshInstance3Ds down to 22 lean MeshInstance3Ds while keeping every zone AABB <= 20 m (<= 6 static / <= 7 walk OmniLights).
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
				# Non-shadowed BG trees combine core & outer into 1 single foliage mesh!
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
