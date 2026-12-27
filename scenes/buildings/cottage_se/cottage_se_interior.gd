extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const PROP_DIR := "res://assets/buildings/props/"

const ROOM_W := 9.40
const ROOM_D := 7.20
const HALF_W := ROOM_W * 0.5
const HALF_D := ROOM_D * 0.5
const WALL_H := 2.75

@onready var walk_bounds: Node = $WalkBounds
@onready var camera_config: Node = $CameraConfig

var _tex_cache: Dictionary = {}
var _dust_motes: Array[Dictionary] = []
var _time_elapsed: float = 0.0
var _omni_count: int = 0


func _ready() -> void:
	walk_bounds.set_meta(&"min_xz", Vector2(-HALF_W + 0.65, -HALF_D + 0.65))
	walk_bounds.set_meta(&"max_xz", Vector2(HALF_W - 0.65, HALF_D - 0.55))

	# Frame entire bakery interior cleanly below HUD & above bottom controls
	camera_config.set_meta(&"min_cam", Vector2(-0.35, -0.35))
	camera_config.set_meta(&"max_cam", Vector2(0.35, 0.35))
	camera_config.set_meta(&"camera_offset", Vector3(0.0, 14.2, 26.8))
	camera_config.set_meta(&"look_offset", Vector3(0.0, 2.05, -0.25))

	_build_interior()


func _process(delta: float) -> void:
	_time_elapsed += delta
	for mote in _dust_motes:
		var m_node := mote["node"] as Node3D
		var base_pos := mote["base"] as Vector3
		var phase: float = float(mote["phase"])
		m_node.position = base_pos + Vector3(
			sin(_time_elapsed * 0.52 + phase) * 0.14,
			sin(_time_elapsed * 0.78 + phase * 1.3) * 0.12,
			cos(_time_elapsed * 0.46 + phase * 0.7) * 0.14
		)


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
	roughness: float = 0.88,
	one_to_one: bool = false
) -> StandardMaterial3D:
	var tex := _load_tex(TEX_DIR + fname)
	var uvs: Vector2 = Vector2.ONE if one_to_one else BuildingStandards.uv_scale_for_surface(surf_w, surf_h, 64.0)
	var m := BuildingStandards.make_nearest_material(tex, null, tint, uvs, roughness, false, Color.BLACK, 0.0)
	m.metallic_specular = 0.0
	m.emission_enabled = false
	return m


func _mat_solid(col: Color, roughness: float = 0.86, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	m.metallic = metallic
	m.metallic_specular = 0.0 if metallic == 0.0 else 0.50
	return m


func _build_interior() -> void:
	# Calibrated warm bakery wood & slate floors + legible cream plaster & side wainscot (Tahap 13B-B ~39 luma)
	var floor_wood := _mat_surf("wood_floor_warm.png", ROOM_W, 3.25, Color(0.74, 0.74, 0.74, 1.0), 0.95)
	var floor_stone := _mat_surf("floor_knight_stone.png", ROOM_W, 3.95, Color(0.86, 0.88, 0.90, 1.0), 0.95)
	var wall_brick := _mat_surf("brick_red_oven.png", ROOM_W, 0.98, Color(0.64, 0.58, 0.55, 1.0), 0.95)
	var wall_brick_side := _mat_surf("wood_dark_beams.png", ROOM_D, 0.98, Color(0.78, 0.73, 0.68, 1.0), 0.92)
	# Tahap 13D-2: desaturated earthy baked-clay oven brick (reduces glaring crimson-orange saturation)
	var wall_brick_1x1 := _mat_surf("brick_red_oven.png", 2.0, 2.0, Color(0.54, 0.52, 0.51, 1.0), 0.96, true)
	var wall_plaster := _mat_surf("plaster_bakery_peeling.png", ROOM_W, WALL_H - 0.98, Color(0.66, 0.62, 0.58, 1.0), 0.96)
	var wall_plaster_side := _mat_surf("plaster_bakery_peeling.png", ROOM_D, WALL_H - 0.98, Color(0.60, 0.57, 0.53, 1.0), 0.96)
	var wood_dark := _mat_surf("wood_dark_beams.png", 2.0, 1.4, Color(0.88, 0.84, 0.80, 1.0), 0.90)
	var wood_counter := _mat_surf("wood_floor_warm.png", 2.2, 1.0, Color(0.86, 0.82, 0.78, 1.0), 0.90)
	var stone_trim := _mat_surf("stone_knight_exterior.png", 2.0, 0.6, Color(0.84, 0.82, 0.80, 1.0), 0.94)
	var rush_mat := _mat_surf("mat_rush_woven.png", 1.70, 0.72, Color(0.76, 0.72, 0.68, 1.0), 0.98)
	var wall_low := _mat_surf("wood_dark_beams.png", 3.8, 0.44, Color(0.74, 0.70, 0.65, 1.0), 0.94)
	var iron_mat := _mat_solid(Color(0.16, 0.17, 0.20, 1.0), 0.48, 0.68)

	# ---------------------------------------------------------
	# 1. TWO-ZONE FLOOR (FRONT WOOD SHOP + BACK STONE KITCHEN + FLOUR FOOTPRINTS)
	# ---------------------------------------------------------
	_add_box(Vector3(ROOM_W + 0.36, 0.30, ROOM_D + 0.36), Vector3(0.0, -0.25, 0.0), wall_low)
	_add_box(Vector3(ROOM_W, 0.16, 3.25), Vector3(0.0, -0.08, 1.975), floor_wood, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(ROOM_W, 0.16, 3.95), Vector3(0.0, -0.08, -1.625), floor_stone, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Exit woven rush mat
	_add_box(Vector3(1.68, 0.025, 0.72), Vector3(0.0, 0.012, HALF_D - 0.34), rush_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Flour footprint trail leading from spilled sack past showcase toward oven & dough table
	var fp1 := _add_prop_sprite("decal_flour_footprints.png", Vector3(-1.85, 0.025, 1.55), 1.65, "center", false, Color(1.0, 0.98, 0.94, 0.95))
	if fp1 != null:
		fp1.shaded = false
		fp1.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		fp1.rotation_degrees = Vector3(-90.0, 18.0, 0.0)
	var fp2 := _add_prop_sprite("decal_flour_footprints.png", Vector3(-0.95, 0.025, -0.35), 1.55, "center", false, Color(1.0, 0.98, 0.94, 0.90))
	if fp2 != null:
		fp2.shaded = false
		fp2.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		fp2.rotation_degrees = Vector3(-90.0, -24.0, 0.0)

	# ---------------------------------------------------------
	# 2. RED-BRICK WAINSCOT + CREAM PLASTER WALLS + TIMBER FRAMING + PEELING BRICK
	# ---------------------------------------------------------
	_add_box(Vector3(ROOM_W + 0.24, 0.98, 0.28), Vector3(0.0, 0.49, -HALF_D - 0.06), wall_brick)
	_add_box(Vector3(ROOM_W + 0.24, WALL_H - 0.98, 0.28), Vector3(0.0, 0.98 + (WALL_H - 0.98) * 0.5, -HALF_D - 0.06), wall_plaster)
	_add_box(Vector3(0.28, 0.98, ROOM_D + 0.24), Vector3(-HALF_W - 0.06, 0.49, 0.0), wall_brick_side)
	_add_box(Vector3(0.28, WALL_H - 0.98, ROOM_D + 0.24), Vector3(-HALF_W - 0.06, 0.98 + (WALL_H - 0.98) * 0.5, 0.0), wall_plaster_side)
	_add_box(Vector3(0.28, 0.98, ROOM_D + 0.24), Vector3(HALF_W + 0.06, 0.49, 0.0), wall_brick_side)
	_add_box(Vector3(0.28, WALL_H - 0.98, ROOM_D + 0.24), Vector3(HALF_W + 0.06, 0.98 + (WALL_H - 0.98) * 0.5, 0.0), wall_plaster_side)

	# Dark timber beams & corner posts
	_add_box(Vector3(ROOM_W + 0.24, 0.16, 0.34), Vector3(0.0, WALL_H - 0.06, -HALF_D - 0.04), wood_dark)
	_add_box(Vector3(ROOM_W + 0.24, 0.10, 0.32), Vector3(0.0, 0.99, -HALF_D - 0.04), wood_dark)
	for px in [-HALF_W + 0.12, -0.25, HALF_W - 0.12]:
		_add_box(Vector3(0.22, WALL_H, 0.22), Vector3(px, WALL_H * 0.5, -HALF_D + 0.06), wood_dark)
	# Diagonal timber braces on back wall
	_add_box(Vector3(0.14, 1.35, 0.14), Vector3(-3.85, 2.05, -HALF_D + 0.08), wood_dark, Vector3(0.0, 0.0, -34.0))
	_add_box(Vector3(0.14, 1.35, 0.14), Vector3(0.45, 2.05, -HALF_D + 0.08), wood_dark, Vector3(0.0, 0.0, 34.0))

	# Peeling plaster patches & warm diamond-lattice side windows
	_add_prop_sprite("decal_peeling_brick.png", Vector3(2.95, 2.08, -HALF_D + 0.10), 0.86, "center", false, Color(0.76, 0.70, 0.66, 1.0))
	_add_prop_sprite("decal_peeling_brick.png", Vector3(-0.75, 1.86, -HALF_D + 0.10), 0.64, "center", false, Color(0.76, 0.70, 0.66, 1.0))
	_add_side_window(Vector3(-HALF_W + 0.10, 1.62, -0.55), 90.0, wood_dark)
	_add_side_window(Vector3(HALF_W - 0.10, 1.62, -0.55), -90.0, wood_dark)

	# Low 0.44m cutaway south wall with open 1.80m center doorway + twin doorway lanterns
	var seg_w: float = HALF_W - 0.90
	_add_box(Vector3(seg_w, 0.44, 0.26), Vector3(-HALF_W + seg_w * 0.5, 0.22, HALF_D + 0.04), wall_low)
	_add_box(Vector3(seg_w, 0.44, 0.26), Vector3(HALF_W - seg_w * 0.5, 0.22, HALF_D + 0.04), wall_low)
	_add_box(Vector3(seg_w + 0.06, 0.08, 0.32), Vector3(-HALF_W + seg_w * 0.5, 0.46, HALF_D + 0.04), wood_dark)
	_add_box(Vector3(seg_w + 0.06, 0.08, 0.32), Vector3(HALF_W - seg_w * 0.5, 0.46, HALF_D + 0.04), wood_dark)
	for sx in [-0.96, 0.96]:
		_add_box(Vector3(0.24, 0.60, 0.24), Vector3(sx, 0.30, HALF_D + 0.04), wall_low)
		_add_box(Vector3(0.16, 0.04, 0.16), Vector3(sx, 0.62, HALF_D + 0.04), iron_mat)
		var d_fl := LayeredOrganicFlame.new()
		d_fl.configure(0.13, 0.19, 0.08, false, null, 0.0)
		d_fl.position = Vector3(sx, 0.64, HALF_D + 0.04)
		add_child(d_fl)

	# Perimeter wall colliders
	_add_collider(Vector3(ROOM_W + 0.6, 3.0, 0.5), Vector3(0.0, 1.5, -HALF_D - 0.1))
	_add_collider(Vector3(ROOM_W + 0.6, 3.0, 0.5), Vector3(0.0, 1.5, HALF_D + 0.2))
	_add_collider(Vector3(0.5, 3.0, ROOM_D + 0.6), Vector3(-HALF_W - 0.1, 1.5, 0.0))
	_add_collider(Vector3(0.5, 3.0, ROOM_D + 0.6), Vector3(HALF_W + 0.1, 1.5, 0.0))

	# ---------------------------------------------------------
	# 3. LIGHTS (STRICT 3 SHADOWLESS OMNILIGHT3D BUDGET + ADDITIVE WARM FLOOR WASH)
	# ---------------------------------------------------------
	var oven_omni := _add_room_omni(Vector3(-2.15, 1.50, -1.25), Color(1.0, 0.76, 0.42, 1.0), 1.48, 8.4)
	var _showcase_omni := _add_room_omni(Vector3(0.50, 2.18, 1.70), Color(1.0, 0.88, 0.74, 1.0), 0.98, 9.6)
	var _kitchen_omni := _add_room_omni(Vector3(1.45, 2.18, -1.85), Color(1.0, 0.88, 0.76, 1.0), 0.82, 8.4)
	_add_additive_floor_glow(Vector3(-1.40, 0.03, -0.60), Vector2(4.8, 4.0), Color(1.0, 0.76, 0.42, 0.11))
	_add_additive_floor_glow(Vector3(0.40, 0.03, 2.05), Vector2(5.8, 3.0), Color(1.0, 0.86, 0.64, 0.10))

	# ---------------------------------------------------------
	# 4. DOMED RED-BRICK OVEN (BACK-LEFT x = -2.25, z = -2.40) + PEEL + FIREWOOD
	# ---------------------------------------------------------
	var oven_pos := Vector3(-2.25, 0.0, -2.40)
	_build_domed_brick_oven(oven_pos, brick_1x1_or(wall_brick_1x1), stone_trim, oven_omni)
	_add_collider(Vector3(2.05, 2.2, 1.72), oven_pos + Vector3(0.0, 1.1, 0.0))

	# Leaning baker's peel beside oven + extra firewood stack + small metal pail
	var peel := _add_prop_sprite("prop_bakery_peel.png", Vector3(-1.08, 0.02, -2.18), 1.42, "bottom", false, Color(0.98, 0.94, 0.88, 1.0))
	if peel != null:
		peel.rotation_degrees = Vector3(0.0, 0.0, -10.0)
	_add_prop_sprite("prop_bakery_firewood_stack.png", Vector3(-0.32, 0.02, -2.72), 0.76, "bottom", false, Color(0.96, 0.92, 0.88, 1.0))
	_add_collider(Vector3(0.92, 0.8, 0.70), Vector3(-0.32, 0.40, -2.72))

	# Small metal water/ash bucket left of oven
	var pail_mat := _mat_solid(Color(0.36, 0.39, 0.44, 1.0), 0.56, 0.45)
	_add_cyl(0.20, 0.38, Vector3(-3.55, 0.20, -2.45), pail_mat)
	_add_collider(Vector3(0.50, 0.5, 0.50), Vector3(-3.55, 0.25, -2.45))

	# ---------------------------------------------------------
	# 5. WHEAT-BREAD PLAQUE, KNEADING TABLE, COOLING RACK & PREP BENCH
	# ---------------------------------------------------------
	# Back wall hanging wheat-bread plaque above kneading table
	_add_box(Vector3(0.04, 0.34, 0.04), Vector3(0.96, 2.38, -HALF_D + 0.14), iron_mat)
	_add_box(Vector3(0.04, 0.34, 0.04), Vector3(1.74, 2.38, -HALF_D + 0.14), iron_mat)
	_add_prop_sprite("sign_bakery_wheat_bread.png", Vector3(1.35, 2.02, -HALF_D + 0.15), 0.96, "center", false, Color(1.02, 0.98, 0.92, 1.0))

	# Dough kneading table (x = +1.35, z = -1.42)
	var tbl_pos := Vector3(1.35, 0.0, -1.42)
	_build_wood_table(tbl_pos, Vector3(1.88, 0.82, 1.02), wood_counter, wood_dark)
	_add_collider(Vector3(1.96, 1.0, 1.12), tbl_pos + Vector3(0.0, 0.50, 0.0))
	var dough_sp := _add_prop_sprite("prop_bakery_dough_tools.png", tbl_pos + Vector3(-0.08, 0.86, 0.04), 0.94, "center", false, Color(1.02, 1.00, 0.96, 1.0))
	if dough_sp != null:
		dough_sp.shaded = false
		dough_sp.rotation_degrees = Vector3(-42.0, 0.0, -2.0)

	# 4-tier bread cooling rack (back-right x = +3.52, z = -2.18)
	_add_prop_sprite("prop_bakery_cooling_rack.png", Vector3(3.52, 0.02, -2.18), 1.82, "bottom", false, Color(0.98, 0.95, 0.90, 1.0))
	_add_collider(Vector3(1.15, 1.8, 0.80), Vector3(3.52, 0.90, -2.18))

	# Left kitchen proofing bench (x = -3.88, z = -0.25) with trays
	var bench_pos := Vector3(-3.88, 0.0, -0.25)
	_build_wood_table(bench_pos, Vector3(0.88, 0.76, 1.72), wood_counter, wood_dark)
	_add_collider(Vector3(0.98, 0.9, 1.82), bench_pos + Vector3(0.0, 0.45, 0.0))
	for tz in [-0.42, 0.36]:
		var tr := _add_prop_sprite("prop_bakery_tray_rolls.png", bench_pos + Vector3(0.0, 0.80, tz), 0.56, "center", false, Color(1.0, 0.96, 0.90, 1.0))
		if tr != null:
			tr.shaded = false
			tr.rotation_degrees = Vector3(-45.0, 0.0, 0.0)

	# ---------------------------------------------------------
	# 6. GLASS & WOOD BREAD SHOWCASE COUNTER + BASKETS + FLOUR SACKS
	# ---------------------------------------------------------
	_build_showcase_counter(wood_counter, wood_dark)

	# Front-left bread basket & spilled open flour sack
	_add_prop_sprite("prop_bakery_bread_basket.png", Vector3(-3.35, 0.02, 1.30), 0.88, "bottom", false, Color(1.05, 1.00, 0.94, 1.0))
	_add_collider(Vector3(0.75, 0.9, 0.75), Vector3(-3.35, 0.45, 1.30))

	_add_prop_sprite("prop_bakery_flour_sack_open.png", Vector3(-3.42, 0.02, 2.52), 0.74, "bottom", false, Color(1.0, 0.98, 0.94, 1.0))
	_add_collider(Vector3(0.90, 0.7, 0.70), Vector3(-3.42, 0.35, 2.52))

	# Front-right upright tied flour sack
	_add_prop_sprite("prop_bakery_flour_sack_tied.png", Vector3(3.68, 0.02, 2.48), 0.82, "bottom", false, Color(1.0, 0.98, 0.94, 1.0))
	_add_collider(Vector3(0.70, 0.8, 0.70), Vector3(3.68, 0.40, 2.48))
	# Tahap 15A anti-slop wear: extra spilled flour dust by kneading table & open sack + crooked stray firewood log
	var flour_int := _mat_solid(Color(0.78, 0.74, 0.67, 1.0), 0.96)
	var log_bark := _mat_solid(Color(0.28, 0.19, 0.13, 1.0), 0.94)
	_add_box(Vector3(0.56, 0.012, 0.36), Vector3(1.22, 0.020, -0.62), flour_int, Vector3(0.0, -14.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.44, 0.012, 0.34), Vector3(-2.88, 0.020, 2.66), flour_int, Vector3(0.0, 26.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.44, 0.09, 0.10), Vector3(-0.82, 0.055, -1.78), log_bark, Vector3(0.0, 28.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	_spawn_dust_sparks()


func brick_1x1_or(m: StandardMaterial3D) -> StandardMaterial3D:
	return m


func _build_domed_brick_oven(pos: Vector3, brick_mat: Material, stone_mat: Material, oven_omni: OmniLight3D) -> void:
	# Hearth pedestal (leaving lower center recess for firewood alcove)
	_add_box(Vector3(0.46, 0.72, 1.48), pos + Vector3(-0.68, 0.36, 0.0), brick_mat)
	_add_box(Vector3(0.46, 0.72, 1.48), pos + Vector3(0.68, 0.36, 0.0), brick_mat)
	_add_box(Vector3(0.94, 0.72, 0.62), pos + Vector3(0.0, 0.36, -0.43), brick_mat)
	_add_box(Vector3(1.96, 0.14, 1.66), pos + Vector3(0.0, 0.76, 0.04), stone_mat)

	# Firewood stored in lower hearth alcove
	_add_prop_sprite("prop_bakery_firewood_stack.png", pos + Vector3(0.0, 0.02, 0.35), 0.56, "bottom", false, Color(0.92, 0.88, 0.82, 1.0))

	# Smooth 16-segment, 7-ring parabolic brick dome in ONE single ArrayMesh (1 draw call, zero harsh facets!)
	var rings: Array[Dictionary] = [
		{"y": 0.82, "r": 0.94},
		{"y": 1.05, "r": 0.93},
		{"y": 1.32, "r": 0.86},
		{"y": 1.60, "r": 0.74},
		{"y": 1.86, "r": 0.56},
		{"y": 2.08, "r": 0.39},
		{"y": 2.26, "r": 0.29},
	]
	var segs: int = 16
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ri in range(rings.size() - 1):
		var y0: float = float(rings[ri]["y"])
		var r0: float = float(rings[ri]["r"])
		var y1: float = float(rings[ri + 1]["y"])
		var r1: float = float(rings[ri + 1]["r"])
		var v0: float = float(ri) * 0.48
		var v1: float = float(ri + 1) * 0.48
		var dy: float = y1 - y0
		var dr: float = r0 - r1
		for seg in range(segs):
			var a0: float = float(seg) * TAU / float(segs)
			var a1: float = float(seg + 1) * TAU / float(segs)
			var u0: float = float(seg) * 0.32
			var u1: float = float(seg + 1) * 0.32
			var p_bl := pos + Vector3(sin(a0) * r0, y0, cos(a0) * r0)
			var p_br := pos + Vector3(sin(a1) * r0, y0, cos(a1) * r0)
			var p_tr := pos + Vector3(sin(a1) * r1, y1, cos(a1) * r1)
			var p_tl := pos + Vector3(sin(a0) * r1, y1, cos(a0) * r1)
			var n0 := Vector3(sin(a0) * dy, dr, cos(a0) * dy).normalized()
			var n1 := Vector3(sin(a1) * dy, dr, cos(a1) * dy).normalized()
			# Strictly CW viewed from outside
			st.set_normal(n0); st.set_uv(Vector2(u0, v0)); st.add_vertex(p_bl)
			st.set_normal(n0); st.set_uv(Vector2(u0, v1)); st.add_vertex(p_tl)
			st.set_normal(n1); st.set_uv(Vector2(u1, v1)); st.add_vertex(p_tr)
			st.set_normal(n0); st.set_uv(Vector2(u0, v0)); st.add_vertex(p_bl)
			st.set_normal(n1); st.set_uv(Vector2(u1, v1)); st.add_vertex(p_tr)
			st.set_normal(n1); st.set_uv(Vector2(u1, v0)); st.add_vertex(p_br)
	var dome_mi := MeshInstance3D.new()
	dome_mi.name = "SmoothBrickOvenDome"
	dome_mi.mesh = st.commit()
	dome_mi.material_override = brick_mat
	add_child(dome_mi)

	# Brick flue stack rising from dome crown + stone cap
	_add_box(Vector3(0.58, 0.82, 0.58), pos + Vector3(0.0, 2.62, 0.0), brick_mat)
	_add_box(Vector3(0.70, 0.12, 0.70), pos + Vector3(0.0, 3.04, 0.0), stone_mat)

	# Dark recessed firechamber mouth + stone arch ring + soot smudge + LayeredOrganicFlame
	var dark_cavity := _mat_solid(Color(0.06, 0.04, 0.04, 1.0), 0.96)
	_add_box(Vector3(0.74, 0.60, 0.22), pos + Vector3(0.0, 1.12, 0.78), dark_cavity, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for k in range(-2, 3):
		var ang: float = float(k) * 0.34
		var vx: float = sin(ang) * 0.44
		var vy: float = 1.24 + cos(ang) * 0.34
		_add_box(Vector3(0.18, 0.14, 0.18), pos + Vector3(vx, vy, 0.82), stone_mat if k == 0 else brick_mat, Vector3(0.0, 0.0, -rad_to_deg(ang)))

	var soot := _add_prop_sprite("decal_soot_smudge.png", pos + Vector3(0.0, 1.66, 0.92), 0.68, "center", false, Color(0.95, 0.95, 0.95, 0.92))
	if soot != null:
		soot.shaded = false
		soot.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED

	var fl := LayeredOrganicFlame.new()
	fl.configure(0.76, 0.66, 0.66, true, oven_omni, 1.48)
	fl.position = pos + Vector3(0.0, 0.88, 0.86)
	add_child(fl)


func _build_showcase_counter(wood_mat: Material, trim_mat: Material) -> void:
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.96, 0.92, 0.84, 0.24)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.roughness = 0.22
	glass_mat.metallic_specular = 0.40
	glass_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	# Lowered waist-high glass & wood display counter (x = +0.05..+3.85, z = +0.58..+1.22, top = 0.82 m)
	# Leaves an open serving gap at x = -0.48 so Ottilie's full body is clearly visible beside the showcase!
	var c_w: float = 3.80
	var c_cx: float = 1.95
	var c_cz: float = 0.90
	_add_box(Vector3(c_w, 0.36, 0.68), Vector3(c_cx, 0.18, c_cz), wood_mat)
	_add_box(Vector3(c_w + 0.06, 0.05, 0.74), Vector3(c_cx, 0.38, c_cz), trim_mat)
	# Lowered glass upper display box & wooden corner uprights
	_add_box(Vector3(c_w - 0.14, 0.38, 0.60), Vector3(c_cx, 0.60, c_cz), glass_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(c_w + 0.06, 0.05, 0.72), Vector3(c_cx, 0.81, c_cz), trim_mat)
	for px in [-1.86, -0.62, 0.62, 1.86]:
		_add_box(Vector3(0.08, 0.40, 0.08), Vector3(c_cx + px, 0.60, c_cz + 0.30), trim_mat)
		_add_box(Vector3(0.08, 0.40, 0.08), Vector3(c_cx + px, 0.60, c_cz - 0.30), trim_mat)
	# Interior display shelves + 3 trays of fresh golden rolls & croissants clearly visible through front glass
	_add_box(Vector3(c_w - 0.16, 0.04, 0.50), Vector3(c_cx, 0.43, c_cz), wood_mat)
	for tx in [0.72, 1.95, 3.18]:
		var tr := _add_prop_sprite("prop_bakery_tray_rolls.png", Vector3(tx, 0.55, c_cz + 0.08), 0.56, "center", false, Color(1.06, 1.00, 0.92, 1.0))
		if tr != null:
			tr.shaded = false
			tr.rotation_degrees = Vector3(-40.0, 0.0, 0.0)
	# Small woven bread basket perched on right corner of showcase top
	_add_prop_sprite("prop_bakery_bread_basket.png", Vector3(3.48, 0.84, c_cz), 0.60, "bottom", false, Color(1.02, 0.98, 0.92, 1.0))

	_add_collider(Vector3(c_w + 0.16, 1.0, 0.86), Vector3(c_cx, 0.50, c_cz))


func _build_wood_table(pos: Vector3, size: Vector3, top_mat: Material, leg_mat: Material) -> void:
	_add_box(Vector3(size.x, 0.10, size.z), pos + Vector3(0.0, size.y - 0.05, 0.0), top_mat)
	var lx: float = size.x * 0.5 - 0.12
	var lz: float = size.z * 0.5 - 0.12
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_add_box(Vector3(0.11, size.y - 0.08, 0.11), pos + Vector3(sx * lx, (size.y - 0.08) * 0.5, sz * lz), leg_mat)
	_add_box(Vector3(size.x - 0.24, 0.06, size.z - 0.24), pos + Vector3(0.0, 0.22, 0.0), leg_mat)


func _add_side_window(pos: Vector3, yaw_deg: float, trim_mat: Material) -> void:
	var tex := _load_tex(TEX_DIR + "window_knight_diamond.png")
	if tex == null:
		return
	var h := Node3D.new()
	h.position = pos
	h.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	add_child(h)
	_add_child_box(h, Vector3(0.96, 0.08, 0.10), Vector3(0.0, -0.44, 0.01), trim_mat)
	_add_child_box(h, Vector3(0.96, 0.08, 0.10), Vector3(0.0, 0.44, 0.01), trim_mat)
	var q := QuadMesh.new()
	q.size = Vector2(0.84, 0.80)
	var wm := StandardMaterial3D.new()
	wm.albedo_texture = tex
	wm.albedo_color = Color(1.04, 0.94, 0.78, 1.0)
	wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = wm
	mi.position = Vector3(0.0, 0.0, 0.02)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.add_child(mi)


func _add_prop_sprite(fname: String, pos: Vector3, height_m: float, anchor_mode: String = "bottom", billboard_y: bool = false, tint: Color = Color.WHITE) -> Sprite3D:
	var tex := _load_tex(PROP_DIR + fname)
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


func _add_quad_cw(p_bl: Vector3, p_br: Vector3, p_tr: Vector3, p_tl: Vector3, mat: Material, u_mul: float = 0.5, v_mul: float = 0.5) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := (p_br - p_bl).cross(p_tl - p_bl).normalized()
	var u_len: float = p_bl.distance_to(p_br) * u_mul
	var v_len: float = p_bl.distance_to(p_tl) * v_mul
	st.set_normal(n); st.set_uv(Vector2(0.0, v_len)); st.add_vertex(p_bl)
	st.set_normal(n); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p_tl)
	st.set_normal(n); st.set_uv(Vector2(u_len, 0.0)); st.add_vertex(p_tr)

	st.set_normal(n); st.set_uv(Vector2(0.0, v_len)); st.add_vertex(p_bl)
	st.set_normal(n); st.set_uv(Vector2(u_len, 0.0)); st.add_vertex(p_tr)
	st.set_normal(n); st.set_uv(Vector2(u_len, v_len)); st.add_vertex(p_br)

	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)


func _add_room_omni(pos: Vector3, col: Color, energy: float, light_range: float) -> OmniLight3D:
	if _omni_count >= 3:
		return null
	var light := BuildingStandards.configure_shadowless_omni(pos, col, energy, light_range, 1.25)
	add_child(light)
	_omni_count += 1
	return light


func _add_additive_floor_glow(pos: Vector3, sz: Vector2, col: Color) -> void:
	var glow_tex := _load_tex("res://assets/textures/hd2d/soft_glow.png")
	if glow_tex == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = glow_tex
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var q := QuadMesh.new()
	q.size = sz
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _spawn_dust_sparks() -> void:
	var spark_mat := _mat_solid(Color(1.0, 0.90, 0.72, 0.76), 0.2, 0.0)
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var q := QuadMesh.new()
	q.size = Vector2(0.036, 0.036)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7409
	for _i in range(10):
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = spark_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bp := Vector3(rng.randf_range(-3.6, 3.6), rng.randf_range(0.65, 2.20), rng.randf_range(-2.8, 2.6))
		mi.position = bp
		add_child(mi)
		_dust_motes.append({"node": mi, "base": bp, "phase": rng.randf_range(0.0, TAU)})


func _add_box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	return _add_child_box(self, size, pos, mat, rot_deg, cast_mode)


func _add_child_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = cast_mode
	parent.add_child(mi)
	return mi


func _add_cyl(radius: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 10
	mi.mesh = cyl
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


func _add_collider(size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	cs.shape = s
	cs.position = pos
	body.add_child(cs)
	add_child(body)
