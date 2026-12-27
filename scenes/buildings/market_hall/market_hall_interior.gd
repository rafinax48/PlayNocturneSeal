extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const PROP_DIR := "res://assets/buildings/props/"

const ROOM_W := 10.60
const ROOM_D := 7.80
const HALF_W := ROOM_W * 0.5
const HALF_D := ROOM_D * 0.5
const WALL_H := 2.85

@onready var walk_bounds: Node = $WalkBounds
@onready var camera_config: Node = $CameraConfig

var _tex_cache: Dictionary = {}
var _dust_motes: Array[Dictionary] = []
var _time_elapsed: float = 0.0
var _omni_count: int = 0


func _ready() -> void:
	walk_bounds.set_meta(&"min_xz", Vector2(-HALF_W + 0.65, -HALF_D + 0.65))
	walk_bounds.set_meta(&"max_xz", Vector2(HALF_W - 0.65, HALF_D - 0.55))

	# Frame entire Night Market Hall cleanly below top HUD & above bottom controls
	camera_config.set_meta(&"min_cam", Vector2(-0.35, -0.35))
	camera_config.set_meta(&"max_cam", Vector2(0.35, 0.35))
	camera_config.set_meta(&"camera_offset", Vector3(0.0, 14.8, 28.6))
	camera_config.set_meta(&"look_offset", Vector3(0.0, 2.15, -0.25))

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
	roughness: float = 0.92,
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


func _mat_solid(col: Color, roughness: float = 0.86, metallic: float = 0.0, em_energy: float = 0.0, em_col: Color = Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	m.metallic = metallic
	m.metallic_specular = 0.0 if metallic == 0.0 else 0.50
	if em_energy > 0.0:
		m.emission_enabled = true
		m.emission = em_col
		m.emission_energy_multiplier = em_energy
	return m


func _build_interior() -> void:
	# Tahap 13D-2: ~0.50 m weathered cobble blocks with softened thin mortar (ZERO harsh black grid!)
	var floor_cobble := _mat_surf("floor_market_cobble_worn.png", ROOM_W, ROOM_D, Color(0.76, 0.77, 0.79, 1.0), 0.96, false, Vector2(ROOM_W * 1.02, ROOM_D * 0.72))
	var floor_wood_edge := _mat_surf("wood_floor_warm.png", 1.55, ROOM_D, Color(0.68, 0.68, 0.66, 1.0), 0.96)
	var wall_plaster_back := _mat_surf("plaster_bakery_peeling.png", ROOM_W, WALL_H - 0.96, Color(0.62, 0.59, 0.55, 1.0), 0.96)
	var wall_plaster_side := _mat_surf("plaster_bakery_peeling.png", ROOM_D, WALL_H - 0.96, Color(0.54, 0.52, 0.49, 1.0), 0.96)
	var wood_wainscot := _mat_surf("wood_dark_beams.png", ROOM_W, 0.96, Color(0.74, 0.70, 0.66, 1.0), 0.92)
	var wood_wainscot_side := _mat_surf("wood_dark_beams.png", ROOM_D, 0.96, Color(0.70, 0.66, 0.62, 1.0), 0.92)
	var wood_dark := _mat_surf("wood_dark_beams.png", 2.0, 1.4, Color(0.84, 0.80, 0.76, 1.0), 0.90)
	var wood_stall := _mat_surf("wood_floor_warm.png", 2.2, 1.0, Color(0.82, 0.78, 0.74, 1.0), 0.90)
	var wood_stall_front := _mat_surf("wood_floor_warm.png", 2.2, 1.0, Color(0.76, 0.68, 0.56, 1.0), 0.92)
	var runner_woven := _mat_surf("mat_rush_woven.png", 3.5, 0.6, Color(0.68, 0.58, 0.44, 1.0), 0.96)
	var vendor_mat := _mat_surf("mat_rush_woven.png", 1.80, 0.90, Color(0.72, 0.64, 0.50, 1.0), 0.98)
	var backdrop_cloth := _mat_surf("mat_rush_woven.png", 2.4, 1.8, Color(0.94, 0.80, 0.64, 1.0), 0.96)
	backdrop_cloth.emission_enabled = true
	backdrop_cloth.emission = Color(0.64, 0.48, 0.34, 1.0)
	backdrop_cloth.emission_energy_multiplier = 0.62
	var backdrop_frame := _mat_surf("wood_floor_warm.png", 2.4, 0.2, Color(0.76, 0.62, 0.46, 1.0), 0.92)
	var canopy_mat := _mat_tex_1x1_cull_off("canopy_market_stripes.png", Color(0.88, 0.84, 0.80, 1.0))
	var rush_mat := _mat_surf("mat_rush_woven.png", 1.80, 0.72, Color(0.76, 0.72, 0.68, 1.0), 0.98)
	var wall_low := _mat_surf("wood_dark_beams.png", 4.2, 0.44, Color(0.70, 0.66, 0.62, 1.0), 0.94)
	var iron_mat := _mat_solid(Color(0.16, 0.17, 0.20, 1.0), 0.48, 0.68)
	var lampion_mat := _mat_solid(Color(1.0, 0.80, 0.40, 1.0), 0.4, 0.0, 0.90, Color(1.0, 0.70, 0.30, 1.0))

	# ---------------------------------------------------------
	# 1. COBBLE MARKET FLOOR + WORN WOOD BORDER PLANKS
	# ---------------------------------------------------------
	_add_box(Vector3(ROOM_W + 0.36, 0.30, ROOM_D + 0.36), Vector3(0.0, -0.25, 0.0), wall_low)
	_add_box(Vector3(ROOM_W, 0.16, ROOM_D), Vector3(0.0, -0.08, 0.0), floor_cobble, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(1.50, 0.02, ROOM_D - 0.2), Vector3(sx * (HALF_W - 0.78), 0.01, 0.0), floor_wood_edge, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(1.80, 0.025, 0.72), Vector3(0.0, 0.012, HALF_D - 0.34), rush_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# ---------------------------------------------------------
	# 2. WALLS, TIMBER FRAMING, BUNTING, PEELING BRICK & LOW SOUTH CUTAWAY
	# ---------------------------------------------------------
	_add_box(Vector3(ROOM_W + 0.24, 0.96, 0.28), Vector3(0.0, 0.48, -HALF_D - 0.06), wood_wainscot)
	_add_box(Vector3(ROOM_W + 0.24, WALL_H - 0.96, 0.28), Vector3(0.0, 0.96 + (WALL_H - 0.96) * 0.5, -HALF_D - 0.06), wall_plaster_back)
	_add_box(Vector3(0.28, 0.96, ROOM_D + 0.24), Vector3(-HALF_W - 0.06, 0.48, 0.0), wood_wainscot_side)
	_add_box(Vector3(0.28, WALL_H - 0.96, ROOM_D + 0.24), Vector3(-HALF_W - 0.06, 0.96 + (WALL_H - 0.96) * 0.5, 0.0), wall_plaster_side)
	_add_box(Vector3(0.28, 0.96, ROOM_D + 0.24), Vector3(HALF_W + 0.06, 0.48, 0.0), wood_wainscot_side)
	_add_box(Vector3(0.28, WALL_H - 0.96, ROOM_D + 0.24), Vector3(HALF_W + 0.06, 0.96 + (WALL_H - 0.96) * 0.5, 0.0), wall_plaster_side)

	# Timber posts, top plate & diagonal braces
	_add_box(Vector3(ROOM_W + 0.24, 0.16, 0.34), Vector3(0.0, WALL_H - 0.06, -HALF_D - 0.04), wood_dark)
	_add_box(Vector3(ROOM_W + 0.24, 0.10, 0.32), Vector3(0.0, 0.97, -HALF_D - 0.04), wood_dark)
	for px in [-HALF_W + 0.12, -1.65, 1.65, HALF_W - 0.12]:
		_add_box(Vector3(0.22, WALL_H, 0.22), Vector3(px, WALL_H * 0.5, -HALF_D + 0.06), wood_dark)
	_add_box(Vector3(0.14, 1.32, 0.14), Vector3(-2.35, 2.10, -HALF_D + 0.08), wood_dark, Vector3(0.0, 0.0, -34.0))
	_add_box(Vector3(0.14, 1.32, 0.14), Vector3(2.35, 2.10, -HALF_D + 0.08), wood_dark, Vector3(0.0, 0.0, 34.0))

	# Asymmetric wear decals & bunting cloth strips (Tahap 15A: subtle uneven hang & tilt!)
	_add_prop_sprite("decal_peeling_brick.png", Vector3(-0.98, 1.24, -HALF_D + 0.11), 0.72, "center", false, Color(0.76, 0.70, 0.66, 1.0))
	_add_prop_sprite("decal_peeling_brick.png", Vector3(2.38, 2.24, -HALF_D + 0.11), 0.64, "center", false, Color(0.76, 0.70, 0.66, 1.0))
	var b_left := _add_prop_sprite("prop_market_bunting_cloth.png", Vector3(-3.35, 2.29, -HALF_D + 0.14), 0.68, "center", false, Color(0.95, 0.90, 0.86, 1.0))
	if b_left != null:
		b_left.rotation_degrees = Vector3(0.0, 0.0, -3.5)
	var b_right := _add_prop_sprite("prop_market_bunting_cloth.png", Vector3(3.35, 2.35, -HALF_D + 0.14), 0.66, "center", false, Color(0.92, 0.88, 0.84, 1.0))
	if b_right != null:
		b_right.rotation_degrees = Vector3(0.0, 0.0, 2.2)

	# Side diamond windows & emissive wall lanterns
	_add_side_window(Vector3(-HALF_W + 0.10, 1.65, -0.35), 90.0, wood_dark)
	_add_side_window(Vector3(HALF_W - 0.10, 1.65, -0.35), -90.0, wood_dark)
	for lx in [-HALF_W + 0.24, HALF_W - 0.24]:
		_add_emissive_lampion(Vector3(lx, 1.48, 1.55), lampion_mat, iron_mat)

	# Back wall Scale & Lantern Emblem Plaque flanked by hanging emissive lampions
	_add_box(Vector3(0.04, 0.36, 0.04), Vector3(-0.42, 2.48, -HALF_D + 0.14), iron_mat)
	_add_box(Vector3(0.04, 0.36, 0.04), Vector3(0.42, 2.48, -HALF_D + 0.14), iron_mat)
	_add_prop_sprite("sign_market_scale_lantern.png", Vector3(0.0, 2.08, -HALF_D + 0.15), 1.04, "center", false, Color(1.00, 0.96, 0.90, 1.0))
	for sx in [-1.18, 1.18]:
		_add_box(Vector3(0.03, 0.65, 0.03), Vector3(sx, 2.42, -HALF_D + 0.24), iron_mat)
		_add_emissive_lampion(Vector3(sx, 1.98, -HALF_D + 0.24), lampion_mat, iron_mat)

	# Low 0.44m cutaway south wall with open 1.90m center doorway
	var seg_w: float = HALF_W - 0.95
	_add_box(Vector3(seg_w, 0.44, 0.26), Vector3(-HALF_W + seg_w * 0.5, 0.22, HALF_D + 0.04), wall_low)
	_add_box(Vector3(seg_w, 0.44, 0.26), Vector3(HALF_W - seg_w * 0.5, 0.22, HALF_D + 0.04), wall_low)
	_add_box(Vector3(seg_w + 0.06, 0.08, 0.32), Vector3(-HALF_W + seg_w * 0.5, 0.46, HALF_D + 0.04), wood_dark)
	_add_box(Vector3(seg_w + 0.06, 0.08, 0.32), Vector3(HALF_W - seg_w * 0.5, 0.46, HALF_D + 0.04), wood_dark)
	for sx in [-1.02, 1.02]:
		_add_box(Vector3(0.24, 0.60, 0.24), Vector3(sx, 0.30, HALF_D + 0.04), wall_low)
		_add_emissive_lampion(Vector3(sx, 0.72, HALF_D + 0.04), lampion_mat, iron_mat)

	_add_collider(Vector3(ROOM_W + 0.6, 3.0, 0.5), Vector3(0.0, 1.5, -HALF_D - 0.1))
	_add_collider(Vector3(ROOM_W + 0.6, 3.0, 0.5), Vector3(0.0, 1.5, HALF_D + 0.2))
	_add_collider(Vector3(0.5, 3.0, ROOM_D + 0.6), Vector3(-HALF_W - 0.1, 1.5, 0.0))
	_add_collider(Vector3(0.5, 3.0, ROOM_D + 0.6), Vector3(HALF_W + 0.1, 1.5, 0.0))

	# ---------------------------------------------------------
	# 3. LIGHTS (STRICT 3 SHADOWLESS OMNILIGHT3D BUDGET, <= 8 PER MESH)
	# ---------------------------------------------------------
	_add_room_omni(Vector3(0.0, 2.25, 0.75), Color(1.0, 0.88, 0.74, 1.0), 0.96, 11.2)
	_add_room_omni(Vector3(-3.35, 1.55, -1.15), Color(1.0, 0.86, 0.68, 1.0), 0.88, 9.8)
	_add_room_omni(Vector3(3.10, 2.05, -1.85), Color(1.0, 0.80, 0.50, 1.0), 0.90, 8.8)

	# ---------------------------------------------------------
	# 4. ENLARGED & ELEVATED CENTRAL SPICE-BASKET ISLAND STALL (x = 0.0, z = +0.10, aisles >= 1.60m!)
	# ---------------------------------------------------------
	var isl_pos := Vector3(0.0, 0.0, 0.10)
	_build_wood_table(isl_pos, Vector3(3.64, 0.82, 1.66), wood_stall_front, wood_dark)
	# Warm patterned tan woven runner along counter front (NO bright white glare!) + raised vendor duckboard (+0.14 m) & warm cloth backdrop so Pip reads crisply (0 new OmniLight3D)
	_add_box(Vector3(3.52, 0.44, 0.05), isl_pos + Vector3(0.0, 0.48, 0.82), wood_stall_front, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(3.62, 0.035, 0.22), isl_pos + Vector3(0.0, 0.83, 0.74), runner_woven, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(3.48, 0.16, 0.03), isl_pos + Vector3(0.0, 0.72, 0.85), runner_woven, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Raised vendor duckboard platform (+0.14 m) behind center opening so Pip's upper torso & hood stand clearly above the 0.82 m counter
	_add_box(Vector3(1.60, 0.12, 0.82), Vector3(0.0, 0.06, -1.08), wood_stall_front, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(1.52, 0.025, 0.74), Vector3(0.0, 0.132, -1.08), vendor_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Warm cream-terracotta woven backdrop extending down to floor behind Pip's hood (0 new OmniLight3D, eliminates dark wainscot strip behind hood!)
	_add_box(Vector3(2.44, 1.84, 0.05), Vector3(0.0, 0.94, -HALF_D + 0.11), backdrop_frame, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(2.28, 1.72, 0.04), Vector3(0.0, 0.92, -HALF_D + 0.14), backdrop_cloth, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var pip_glow_tex := _load_tex("res://assets/textures/hd2d/soft_glow.png")
	if pip_glow_tex != null:
		var glow_mat := StandardMaterial3D.new()
		glow_mat.albedo_texture = pip_glow_tex
		glow_mat.albedo_color = Color(0.92, 0.74, 0.46, 0.22)
		glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var gq := QuadMesh.new()
		gq.size = Vector2(1.90, 1.45)
		var gmi := MeshInstance3D.new()
		gmi.mesh = gq
		gmi.material_override = glow_mat
		gmi.position = Vector3(0.0, 1.12, -1.62)
		gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(gmi)
	# Split stepped side spice shelves (leaving open 1.24 m center serving window at y = 0.82 m so Pip is never hidden!)
	for sx in [-1.06, 1.06]:
		_add_box(Vector3(0.86, 0.36, 0.68), isl_pos + Vector3(sx, 1.00, -0.06), wood_stall_front)
		_add_box(Vector3(0.92, 0.05, 0.74), isl_pos + Vector3(sx, 1.20, -0.06), runner_woven)
	for gx in [-1.58, 1.58]:
		_add_box(Vector3(0.11, 1.48, 0.11), isl_pos + Vector3(gx, 1.52, -0.10), wood_dark)
	_add_box(Vector3(3.44, 0.12, 0.14), isl_pos + Vector3(0.0, 2.24, -0.10), wood_dark)
	_add_emissive_lampion(isl_pos + Vector3(-1.26, 2.00, -0.10), lampion_mat, iron_mat)
	_add_emissive_lampion(isl_pos + Vector3(1.26, 2.00, -0.10), lampion_mat, iron_mat)
	# Spice baskets, glass jars & brass balance scale flanking the open center serving gap
	_add_prop_sprite("prop_market_spice_baskets.png", isl_pos + Vector3(-1.14, 0.84, 0.34), 0.78, "bottom", false, Color(0.96, 0.92, 0.88, 1.0))
	_add_prop_sprite("prop_market_spice_baskets.png", isl_pos + Vector3(0.0, 0.84, 0.42), 0.56, "bottom", false, Color(0.95, 0.91, 0.86, 1.0))
	_add_prop_sprite("prop_market_spice_baskets.png", isl_pos + Vector3(1.14, 0.84, 0.34), 0.78, "bottom", false, Color(0.96, 0.92, 0.88, 1.0))
	_add_prop_sprite("prop_market_spice_jars.png", isl_pos + Vector3(-1.06, 1.24, -0.04), 0.64, "bottom", false, Color(0.96, 0.92, 0.88, 1.0))
	_add_prop_sprite("prop_market_jewelry_scale.png", isl_pos + Vector3(1.06, 1.24, -0.04), 0.64, "bottom", false, Color(0.98, 0.94, 0.88, 1.0))
	# Asymmetric floor spice baskets hugging island front corners + Tahap 15A spilled spice dust & post rope wear
	_add_prop_sprite("prop_market_spice_baskets.png", isl_pos + Vector3(1.38, 0.02, 1.12), 0.62, "bottom", false, Color(1.00, 0.96, 0.92, 1.0))
	var spice_ochre := _mat_solid(Color(0.56, 0.38, 0.14, 1.0), 0.98)
	var spice_paprika := _mat_solid(Color(0.48, 0.18, 0.13, 1.0), 0.98)
	_add_box(Vector3(0.42, 0.012, 0.30), isl_pos + Vector3(1.18, 0.014, 1.40), spice_ochre, Vector3(0.0, 18.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.28, 0.012, 0.22), isl_pos + Vector3(-1.32, 0.014, 1.04), spice_paprika, Vector3(0.0, -24.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.20, 0.010, 0.16), isl_pos + Vector3(0.92, 0.013, 1.24), spice_paprika, Vector3(0.0, 32.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Worn iron/rope reinforcement collar on left gantry post
	_add_box(Vector3(0.14, 0.12, 0.14), isl_pos + Vector3(-1.58, 1.02, -0.10), iron_mat, Vector3(0.0, 4.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_collider(Vector3(3.74, 1.25, 1.74), isl_pos + Vector3(0.0, 0.625, 0.0))

	# ---------------------------------------------------------
	# 5. BACK-LEFT FABRIC & JEWELRY STALL (under muted striped cloth canopy)
	# ---------------------------------------------------------
	var fab_pos := Vector3(-3.25, 0.0, -2.42)
	_build_wood_table(fab_pos, Vector3(2.40, 0.80, 1.05), wood_stall, wood_dark)
	for cx in [-1.14, 1.14]:
		for cz in [-0.46, 0.46]:
			_add_box(Vector3(0.11, 2.15, 0.11), fab_pos + Vector3(cx, 1.08, cz), wood_dark)
	# Tahap 15A: worn hemp rope lashing & iron cuff on front fabric-stall posts
	var rope_wear := _mat_solid(Color(0.44, 0.36, 0.24, 1.0), 0.96)
	_add_box(Vector3(0.14, 0.14, 0.14), fab_pos + Vector3(-1.14, 1.42, 0.46), rope_wear, Vector3(0.0, 6.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.14, 0.10, 0.14), fab_pos + Vector3(1.14, 0.92, 0.46), iron_mat, Vector3(0.0, -4.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var fab_canopy := MeshInstance3D.new()
	var cq := QuadMesh.new()
	cq.size = Vector2(2.68, 1.48)
	fab_canopy.mesh = cq
	fab_canopy.material_override = canopy_mat
	fab_canopy.position = fab_pos + Vector3(0.0, 2.08, 0.04)
	fab_canopy.rotation_degrees = Vector3(-68.0, 0.0, 0.0)
	add_child(fab_canopy)
	_add_emissive_lampion(fab_pos + Vector3(1.05, 1.72, 0.48), lampion_mat, iron_mat)
	_add_prop_sprite("prop_market_fabric_rolls.png", fab_pos + Vector3(-0.62, 0.82, 0.02), 0.96, "bottom", false, Color(1.02, 0.98, 0.94, 1.0))
	_add_prop_sprite("prop_market_jewelry_scale.png", fab_pos + Vector3(0.55, 0.82, 0.08), 0.72, "bottom", false, Color(1.04, 1.00, 0.94, 1.0))
	_add_collider(Vector3(2.50, 1.2, 1.15), fab_pos + Vector3(0.0, 0.60, 0.0))

	# ---------------------------------------------------------
	# 6. BACK-RIGHT WHEELED SKEWER FOOD CART & ASYMMETRIC VISITOR BENCHES
	# ---------------------------------------------------------
	var cart_pos := Vector3(3.15, 0.0, -2.35)
	_add_prop_sprite("prop_market_skewer_cart.png", cart_pos, 2.05, "bottom", false, Color(1.02, 0.98, 0.94, 1.0))
	var brazier_fl := LayeredOrganicFlame.new()
	brazier_fl.configure(0.24, 0.28, 0.14, false, null, 0.0)
	brazier_fl.position = cart_pos + Vector3(-0.34, 0.96, 0.14)
	add_child(brazier_fl)
	_add_emissive_lampion(cart_pos + Vector3(-0.84, 1.56, 0.12), lampion_mat, iron_mat)
	_add_collider(Vector3(1.95, 1.4, 1.05), cart_pos + Vector3(0.0, 0.70, 0.0))

	var b1 := _add_prop_sprite("prop_market_bench.png", Vector3(2.15, 0.02, -1.28), 0.56, "bottom", false, Color(0.98, 0.94, 0.90, 1.0))
	if b1 != null:
		b1.rotation_degrees = Vector3(0.0, 14.0, 0.0)
	var b2 := _add_prop_sprite("prop_market_bench.png", Vector3(3.92, 0.02, -1.24), 0.56, "bottom", false, Color(0.98, 0.94, 0.90, 1.0))
	if b2 != null:
		b2.rotation_degrees = Vector3(0.0, -11.0, 0.0)

	# ---------------------------------------------------------
	# 7. ASYMMETRIC 3D VOLUMETRIC CORNER CRATES & BARRELS (replaces flat 2D corner crate planes!)
	# ---------------------------------------------------------
	_build_3d_crate_stack(Vector3(-4.18, 0.0, 2.62), false, wood_stall, wood_dark, iron_mat)
	_add_collider(Vector3(1.36, 1.25, 1.18), Vector3(-4.18, 0.625, 2.62))

	_add_prop_sprite("prop_market_barrels_sack.png", Vector3(-4.15, 0.02, -0.35), 0.96, "bottom", false, Color(0.98, 0.94, 0.90, 1.0))
	_add_collider(Vector3(0.95, 1.0, 0.90), Vector3(-4.15, 0.50, -0.35))

	_add_prop_sprite("prop_market_barrels_sack.png", Vector3(4.15, 0.02, 0.25), 0.96, "bottom", false, Color(0.98, 0.94, 0.90, 1.0))
	_add_collider(Vector3(0.95, 1.0, 0.90), Vector3(4.15, 0.50, 0.25))

	_build_3d_crate_stack(Vector3(4.18, 0.0, 2.64), true, wood_stall, wood_dark, iron_mat)
	_add_collider(Vector3(1.36, 1.25, 1.18), Vector3(4.18, 0.625, 2.64))

	_spawn_dust_sparks()


func _build_3d_crate_stack(origin: Vector3, mirror_x: bool, plank_mat: Material, frame_mat: Material, iron_mat: Material) -> void:
	var sx: float = -1.0 if mirror_x else 1.0
	# Crate A: Large bottom cargo crate
	_build_3d_crate(origin + Vector3(-0.22 * sx, 0.0, -0.10), Vector3(0.70, 0.62, 0.66), 6.0 * sx, plank_mat, frame_mat, iron_mat)
	# Crate B: Medium front-side crate skewed slightly
	_build_3d_crate(origin + Vector3(0.40 * sx, 0.0, 0.22), Vector3(0.56, 0.50, 0.54), -11.0 * sx, plank_mat, frame_mat, iron_mat)
	# Crate C: Smaller stacked top crate resting askew on Crate A
	_build_3d_crate(origin + Vector3(-0.14 * sx, 0.62, -0.06), Vector3(0.50, 0.44, 0.48), -16.0 * sx, plank_mat, frame_mat, iron_mat)


func _build_3d_crate(pos: Vector3, sz: Vector3, yaw_deg: float, plank_mat: Material, frame_mat: Material, iron_mat: Material) -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	add_child(h)
	# Solid recessed wooden plank core
	_add_child_box(h, sz - Vector3(0.04, 0.04, 0.04), Vector3(0.0, sz.y * 0.5, 0.0), plank_mat)
	# Top & bottom projecting wooden edge battens + 4 corner timber stiles
	_add_child_box(h, Vector3(sz.x, 0.06, sz.z), Vector3(0.0, sz.y - 0.03, 0.0), frame_mat)
	_add_child_box(h, Vector3(sz.x, 0.06, sz.z), Vector3(0.0, 0.03, 0.0), frame_mat)
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			_add_child_box(h, Vector3(0.065, sz.y, 0.065), Vector3(cx * (sz.x * 0.5 - 0.03), sz.y * 0.5, cz * (sz.z * 0.5 - 0.03)), frame_mat)
	# Subtle forged-iron mid-strap band around crate
	_add_child_box(h, Vector3(sz.x + 0.012, 0.035, sz.z + 0.012), Vector3(0.0, sz.y * 0.52, 0.0), iron_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _mat_tex_1x1_cull_off(fname: String, tint: Color) -> StandardMaterial3D:
	var m := _mat_surf(fname, 2.0, 2.0, tint, 0.94, true)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _add_emissive_lampion(pos: Vector3, glow_mat: Material, cap_mat: Material) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.11
	cyl.bottom_radius = 0.09
	cyl.height = 0.24
	cyl.radial_segments = 8
	var mi := MeshInstance3D.new()
	mi.mesh = cyl
	mi.material_override = glow_mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_add_box(Vector3(0.18, 0.035, 0.18), pos + Vector3(0.0, 0.13, 0.0), cap_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.15, 0.035, 0.15), pos + Vector3(0.0, -0.13, 0.0), cap_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _build_wood_table(pos: Vector3, size: Vector3, top_mat: Material, leg_mat: Material) -> void:
	_add_box(Vector3(size.x, 0.10, size.z), pos + Vector3(0.0, size.y - 0.05, 0.0), top_mat)
	_add_box(Vector3(size.x - 0.12, size.y - 0.12, size.z - 0.12), pos + Vector3(0.0, (size.y - 0.12) * 0.5, 0.0), leg_mat)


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
	wm.albedo_color = Color(0.96, 0.86, 0.68, 1.0)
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


func _add_room_omni(pos: Vector3, col: Color, energy: float, light_range: float) -> OmniLight3D:
	if _omni_count >= 3:
		return null
	var light := BuildingStandards.configure_shadowless_omni(pos, col, energy, light_range, 1.25)
	add_child(light)
	_omni_count += 1
	return light


func _spawn_dust_sparks() -> void:
	var spark_mat := _mat_solid(Color(1.0, 0.88, 0.56, 0.72), 0.2, 0.0)
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var q := QuadMesh.new()
	q.size = Vector2(0.036, 0.036)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8409
	for _i in range(10):
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = spark_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bp := Vector3(rng.randf_range(-4.0, 4.0), rng.randf_range(0.65, 2.20), rng.randf_range(-3.0, 2.8))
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
