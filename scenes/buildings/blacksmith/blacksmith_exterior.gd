extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const PROP_DIR := "res://assets/buildings/props/"

# Blacksmith Forge (blacksmith) Tahap 11B — Working Smithy Exterior + Shell Fix #5 + Unique Props
# Shell Fix #5: Neutral cool-weathered oak Dutch door & cool-neutral door fill light
# (cancels warm streetlamp bleed so the door clearly reads as oak wood, NOT orange!).
# Strict working-smithy palette: soot-black (#262424), iron-ash (#56534F),
# scorched brick (#5C3428), copper/bronze (#8C6239), weathered/charred oak (#5E4530/#685541),
# ember-orange (#E86A1E) ONLY at fire points. NO blue, NO ivory, NO burgundy.
# Chimney peak: 5.22 m strictly BELOW library (5.62 m).
# Uniform label meta across code, docs & diagram: door_label_y = 2.95, door_label_z = -0.18.

var _tex_cache: Dictionary = {}


func _ready() -> void:
	set_meta(&"door_label_y", 2.95)
	set_meta(&"door_label_z", -0.18)
	_build_exterior()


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


func _mat_solid(col: Color, roughness: float = 0.86, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	m.metallic = metallic
	m.metallic_specular = 0.0 if metallic == 0.0 else 0.42
	return m


func _build_exterior() -> void:
	# Doubled BoxMesh UV factor (2.0x) yields crisp ~0.5 m ashlar stones & proper 32 px/m masonry feel
	var stone_wall := _mat_tex("stone_forge_soot.png", 3.8, 1.6, Color(0.80, 0.77, 0.74, 1.0), 0.95, false, Vector2(3.8, 1.6))
	var stone_chimney := _mat_tex("stone_forge_soot.png", 1.8, 3.8, Color(0.76, 0.73, 0.70, 1.0), 0.96, false, Vector2(1.8, 3.8))
	var stone_side := _mat_tex("stone_forge_soot.png", 3.2, 2.5, Color(0.66, 0.63, 0.60, 1.0), 0.96, false, Vector2(3.2, 2.5))
	var stone_step := _mat_tex("stone_forge_soot.png", 1.6, 0.4, Color(0.92, 0.88, 0.83, 1.0), 0.93, false, Vector2(1.6, 0.4))
	var stone_pad := _mat_tex("floor_forge_flagstone.png", 2.6, 2.2, Color(0.78, 0.75, 0.72, 1.0), 0.96, false, Vector2(2.6, 2.2))

	var brick_base := _mat_tex("brick_forge_scorched.png", 3.8, 0.95, Color(0.78, 0.68, 0.64, 1.0), 0.95, false, Vector2(3.8, 0.95))
	var brick_arch := _mat_tex("brick_forge_scorched.png", 1.5, 1.2, Color(0.82, 0.70, 0.65, 1.0), 0.94, false, Vector2(1.5, 1.2))
	var brick_cap := _mat_tex("brick_forge_scorched.png", 1.6, 0.35, Color(0.84, 0.70, 0.64, 1.0), 0.93, false, Vector2(1.6, 0.35))

	var roof_soot := _mat_tex("roof_forge_soot_dark.png", 4.1, 2.2, Color(0.96, 0.92, 0.88, 1.0), 0.90, false, Vector2(4.1, 2.2))
	roof_soot.cull_mode = BaseMaterial3D.CULL_DISABLED
	var roof_lean := _mat_tex("roof_forge_soot_dark.png", 2.5, 2.2, Color(0.94, 0.90, 0.86, 1.0), 0.90, false, Vector2(2.5, 2.2))
	roof_lean.cull_mode = BaseMaterial3D.CULL_DISABLED

	var wood_charred := _mat_tex("wood_forge_charred.png", 1.6, 2.4, Color(0.92, 0.86, 0.80, 1.0), 0.92)
	# Neutral warm tint so Nano Banana oak Dutch door reads as medium-brown oak (zero saturated red-orange cast)
	var door_dutch := _mat_tex("door_forge_dutch_oak.png", 1.16, 1.78, Color(0.86, 0.84, 0.80, 1.0), 0.88, true)
	var iron_mat := _mat_solid(Color(0.15, 0.14, 0.14, 1.0), 0.50, 0.65)
	var bronze_mat := _mat_solid(Color(0.55, 0.38, 0.22, 1.0), 0.44, 0.56)
	var soot_dark := _mat_solid(Color(0.10, 0.09, 0.09, 1.0), 0.98, 0.0)
	var ember_bed := _mat_solid(Color(0.85, 0.34, 0.09, 1.0), 0.85, 0.0)
	ember_bed.emission_enabled = true
	ember_bed.emission = Color(0.95, 0.42, 0.10, 1.0)
	ember_bed.emission_energy_multiplier = 1.05

	var win_dark := _mat_solid(Color(0.16, 0.14, 0.13, 1.0), 0.45, 0.12)
	win_dark.emission_enabled = true
	win_dark.emission = Color(0.65, 0.38, 0.16, 1.0)
	win_dark.emission_energy_multiplier = 0.22

	# ---------------------------------------------------------
	# 1. BROAD LOW MAIN WORKSHOP (x = -2.85..+0.95, w = 3.80m, z = -4.18..-1.04)
	# ---------------------------------------------------------
	var w_cx: float = -0.95
	var w_w: float = 3.80
	var w_d: float = 3.14
	var w_cz: float = -2.61

	# Lower scorched fire-brick band (0.00..0.92 m)
	_add_box(Vector3(w_w, 0.92, w_d), Vector3(w_cx, 0.46, w_cz), brick_base)
	# Slightly wider stone drip-ledge sill between brick & upper soot stone
	_add_box(Vector3(w_w + 0.08, 0.09, w_d + 0.08), Vector3(w_cx, 0.94, w_cz), stone_step)
	# Upper soot-stained iron-ash stone wall (0.98..2.45 m)
	_add_box(Vector3(w_w, 1.48, w_d), Vector3(w_cx, 1.72, w_cz), stone_wall)
	# Darker weathered side wall sheathing on west face
	_add_box(Vector3(0.06, 2.45, w_d - 0.04), Vector3(-2.86, 1.225, w_cz), stone_side)

	# Asymmetric low-pitched gable end & heavy charred corner timber posts
	for tx in [-2.82, 0.92]:
		_add_box(Vector3(0.18, 2.48, 0.18), Vector3(tx, 1.24, -1.03), wood_charred)
		_add_box(Vector3(0.18, 2.48, 0.18), Vector3(tx, 1.24, -4.17), wood_charred)
	_add_box(Vector3(w_w + 0.14, 0.14, 0.20), Vector3(w_cx, 2.44, -1.02), wood_charred)

	# Low-pitched gable wall infill (triangle from eave 2.45 -> ridge 3.42)
	var gable_mesh := _create_prism_mesh(w_w, 0.97, 0.24)
	var gable_mi := MeshInstance3D.new()
	gable_mi.mesh = gable_mesh
	gable_mi.material_override = stone_wall
	gable_mi.position = Vector3(w_cx, 2.45, -1.16)
	add_child(gable_mi)
	var gable_back := MeshInstance3D.new()
	gable_back.mesh = gable_mesh
	gable_back.material_override = stone_side
	gable_back.position = Vector3(w_cx, 2.45, -4.06)
	add_child(gable_back)

	# Soot-dark roof planes (ridge y = 3.42 m, eave y = 2.42 m, slope spans X!)
	var half_span: float = 2.08
	var rise: float = 1.00
	var slope_len: float = sqrt(half_span * half_span + rise * rise) + 0.10
	var slope_deg: float = rad_to_deg(atan2(rise, half_span))
	for sx in [-1.0, 1.0]:
		_add_box(
			Vector3(slope_len, 0.13, w_d + 0.34),
			Vector3(w_cx + sx * half_span * 0.5, 2.42 + rise * 0.5, w_cz),
			roof_soot,
			Vector3(0.0, 0.0, -sx * slope_deg)
		)
	# Heavy charred timber ridge beam + tarnished bronze end caps
	_add_box(Vector3(0.18, 0.14, w_d + 0.42), Vector3(w_cx, 3.45, w_cz), wood_charred)
	_add_box(Vector3(0.22, 0.12, 0.08), Vector3(w_cx, 3.45, -0.84), bronze_mat)

	# Small recessed iron-barred workshop window on west facade (x = -2.28, y = 1.36..1.94)
	_add_box(Vector3(0.62, 0.10, 0.22), Vector3(-2.28, 1.33, -0.99), stone_step)
	_add_box(Vector3(0.62, 0.10, 0.22), Vector3(-2.28, 1.97, -0.99), wood_charred)
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(0.09, 0.58, 0.18), Vector3(-2.28 + sx * 0.27, 1.65, -1.01), wood_charred)
	_add_box(Vector3(0.46, 0.54, 0.06), Vector3(-2.28, 1.65, -1.05), win_dark, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.04, 0.56, 0.06), Vector3(-2.28, 1.65, -0.98), iron_mat)
	_add_box(Vector3(0.48, 0.04, 0.06), Vector3(-2.28, 1.65, -0.98), iron_mat)

	# Subtle soot stain patch above east side of main roof near chimney (anti-slop weathering)
	_add_box(Vector3(0.65, 0.03, 0.90), Vector3(0.55, 2.86, -1.95), soot_dark, Vector3(0.0, 0.0, -slope_deg), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# ---------------------------------------------------------
	# 2. MASSIVE TAPERING CHIMNEY & SCORCHED-BRICK CAP (peak 5.22 m < 5.62 m!)
	# ---------------------------------------------------------
	# Lower chimney base (x = +1.05..+2.65, z = -3.95..-2.15, y = 0..2.75 m)
	_add_box(Vector3(1.60, 2.75, 1.80), Vector3(1.85, 1.375, -3.05), stone_chimney)
	# Mid tapered shaft (y = 2.75..4.15 m)
	_add_box(Vector3(1.42, 1.42, 1.56), Vector3(1.85, 3.45, -3.05), stone_chimney)
	# Upper tapered shaft (y = 4.15..5.02 m)
	_add_box(Vector3(1.26, 0.88, 1.36), Vector3(1.85, 4.58, -3.05), stone_chimney)
	# Heavy iron tension bands with bronze corner rivets
	for band_cfg in [
		{"y": 3.10, "w": 1.48, "d": 1.62},
		{"y": 4.15, "w": 1.32, "d": 1.42},
	]:
		var by: float = float(band_cfg["y"])
		var bw: float = float(band_cfg["w"])
		var bd: float = float(band_cfg["d"])
		_add_box(Vector3(bw, 0.11, bd), Vector3(1.85, by, -3.05), iron_mat)
		for sx in [-1.0, 1.0]:
			_add_box(Vector3(0.06, 0.06, 0.06), Vector3(1.85 + sx * (bw * 0.42), by, -3.05 + bd * 0.51), bronze_mat)
	# Scorched-brick chimney collar & soot crown (exact top y = 5.22 m!)
	_add_box(Vector3(1.46, 0.20, 1.54), Vector3(1.85, 5.12, -3.05), brick_cap)
	_add_box(Vector3(0.96, 0.06, 1.02), Vector3(1.85, 5.19, -3.05), soot_dark)

	# ---------------------------------------------------------
	# 3. OPEN EAST LEAN-TO CANOPY & GLOWING FACADE FORGE OPENING
	# ---------------------------------------------------------
	# Dark stone outdoor work pad (empty slot reserved for 11B outdoor anvil, water barrel & coal heap)
	_add_box(Vector3(2.38, 0.10, 2.02), Vector3(1.68, 0.05, -1.16), stone_pad)

	# Slanted lean-to roof (x = +0.55..+2.82, z = -2.15..-0.20, back y = 2.68 -> front y = 2.04)
	var lt_depth: float = 2.06
	var lt_rise: float = 0.64
	var lt_len: float = sqrt(lt_depth * lt_depth + lt_rise * lt_rise) + 0.10
	var lt_ang: float = rad_to_deg(atan2(lt_rise, lt_depth))
	_add_box(
		Vector3(2.36, 0.12, lt_len),
		Vector3(1.68, 2.38, -1.14),
		roof_lean,
		Vector3(lt_ang, 0.0, 0.0)
	)
	# Bronze drip fascia across lean-to front edge
	_add_box(Vector3(2.38, 0.08, 0.08), Vector3(1.68, 2.02, -0.14), bronze_mat)
	# Heavy charred timber canopy posts + diagonal knee braces (asymmetric wear)
	for px in [0.64, 2.72]:
		_add_box(Vector3(0.15, 2.04, 0.15), Vector3(px, 1.02, -0.28), wood_charred)
		_add_box(Vector3(0.18, 0.10, 0.18), Vector3(px, 0.14, -0.28), stone_step)
		_add_box(Vector3(0.09, 0.56, 0.09), Vector3(px, 1.82, -0.50), wood_charred, Vector3(-42.0, 0.0, 0.0))

	# Glowing arched facade forge opening behind lean-to (x = +1.72, z = -2.12)
	var fx: float = 1.72
	_add_box(Vector3(1.36, 0.64, 0.30), Vector3(fx, 0.32, -2.12), brick_arch)
	_add_box(Vector3(1.44, 0.10, 0.38), Vector3(fx, 0.66, -2.08), stone_step)
	# Side jambs & brick firebox interior recess
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(0.24, 0.86, 0.28), Vector3(fx + sx * 0.54, 1.12, -2.11), brick_arch)
	_add_box(Vector3(0.88, 0.90, 0.16), Vector3(fx, 1.14, -2.16), soot_dark)
	# Scorched brick arch lintel segments over forge mouth
	for ai in range(5):
		var t: float = lerpf(-1.0, 1.0, float(ai) / 4.0)
		var ax: float = fx + t * 0.44
		var ay: float = 1.50 + (1.0 - t * t) * 0.19
		_add_box(Vector3(0.26, 0.20, 0.30), Vector3(ax, ay, -2.09), brick_arch, Vector3(0.0, 0.0, -t * 26.0))
	# Glowing ember bed + LayeredOrganicFlame + soft additive glow halo
	_add_box(Vector3(0.76, 0.10, 0.28), Vector3(fx, 0.75, -2.06), ember_bed, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var forge_flame := LayeredOrganicFlame.new()
	forge_flame.configure(0.62, 0.66, 0.28, false, null, 0.0)
	forge_flame.position = Vector3(fx, 0.80, -2.04)
	add_child(forge_flame)
	_add_soft_glow_quad(Vector3(fx, 1.18, -1.88), Vector2(1.42, 1.32), Color(0.95, 0.44, 0.12, 0.20))

	# ---------------------------------------------------------
	# 4. STANDARDIZED OAK DUTCH DOOR (pintu setengah, x = -1.15)
	# ---------------------------------------------------------
	BuildingStandards.build_standard_door_assembly(
		self,
		Vector3(-1.15, 0.14, -1.00),
		Vector2(1.16, 1.78),
		door_dutch,
		wood_charred,
		stone_step,
		iron_mat,
		false
	)
	# Wrought-iron neutral-warm wall lantern left of door (keeps door legible against night & forge!)
	var lpos := Vector3(-1.96, 1.66, -0.84)
	_add_box(Vector3(0.05, 0.05, 0.20), lpos + Vector3(0.0, 0.15, -0.09), iron_mat)
	_add_box(Vector3(0.18, 0.04, 0.18), lpos + Vector3(0.0, 0.11, 0.0), iron_mat)
	_add_box(Vector3(0.16, 0.04, 0.16), lpos + Vector3(0.0, -0.10, 0.0), iron_mat)
	var door_flame := LayeredOrganicFlame.new()
	door_flame.configure(0.13, 0.19, 0.06, false, null, 0.0)
	door_flame.position = lpos + Vector3(0.0, -0.04, 0.0)
	add_child(door_flame)

	# ---------------------------------------------------------
	# 4.5. UNIQUE EXTERIOR SMITHY PROPS & SOOT WEAR (Tahap 11B)
	# ---------------------------------------------------------
	# Wall-mounted anvil signboard bracket (far west, clear of door, window & label!)
	_add_box(Vector3(0.06, 0.06, 0.24), Vector3(-2.55, 2.44, -0.92), iron_mat)
	_add_ext_sprite("sign_forge_anvil.png", Vector3(-2.55, 2.24, -0.82), 0.62, "center", Color(0.92, 0.90, 0.88, 1.0))
	# Horseshoes hung above door-left lantern & small leaning tool rack at west brick base
	_add_ext_sprite("prop_forge_horseshoes.png", Vector3(-1.90, 2.02, -0.98), 0.44, "center", Color(0.92, 0.90, 0.88, 1.0))
	_add_ext_sprite("prop_forge_ext_tool_rack.png", Vector3(-2.46, 0.0, -0.84), 0.98, "bottom", Color(0.90, 0.88, 0.86, 1.0))
	# Under east lean-to canopy: outdoor anvil, quench water barrel & coal heap
	_add_ext_sprite("prop_forge_outdoor_anvil.png", Vector3(1.68, 0.10, -0.96), 0.98, "bottom", Color(0.95, 0.90, 0.86, 1.0))
	_add_ext_sprite("prop_forge_water_barrel.png", Vector3(0.94, 0.10, -0.68), 0.86, "bottom", Color(0.90, 0.88, 0.86, 1.0))
	_add_ext_sprite("prop_forge_coal_heap.png", Vector3(2.38, 0.10, -1.32), 0.62, "bottom", Color(0.88, 0.86, 0.86, 1.0))
	# Soot smudge wear decal directly above glowing arched forge mouth + Tahap 15A spilled coal lumps & crooked post strap
	_add_alpha_decal("decal_forge_soot_arch.png", Vector3(1.72, 1.86, -2.01), Vector2(1.18, 0.72), Vector3.ZERO, 0.76)
	_add_box(Vector3(0.19, 0.10, 0.19), Vector3(0.64, 1.18, -0.28), iron_mat, Vector3(0.0, 0.0, 6.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for cl in [
		Vector3(2.12, 0.125, -0.92),
		Vector3(2.26, 0.12, -0.78),
		Vector3(1.94, 0.118, -0.66),
		Vector3(2.44, 0.125, -1.04),
	]:
		_add_box(Vector3(0.10, 0.06, 0.09), cl, soot_dark, Vector3(8.0, cl.x * 45.0, -6.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# ---------------------------------------------------------
	# 5. STRICT 2 SHADOWLESS OMNILIGHT3Ds
	# Fix #5: Cool-neutral moonlit door fill cancels amber streetlamp bleed so Dutch door reads oak!
	# ---------------------------------------------------------
	add_child(BuildingStandards.configure_shadowless_omni(
		Vector3(-1.18, 1.86, -0.22),
		Color(0.98, 0.88, 0.74, 1.0),
		0.72,
		3.4,
		1.36
	))
	add_child(BuildingStandards.configure_shadowless_omni(
		Vector3(1.72, 1.38, -1.32),
		Color(1.0, 0.54, 0.22, 1.0),
		0.86,
		3.0,
		1.55
	))

	# ---------------------------------------------------------
	# 6. COLLIDERS (main workshop + chimney + lean-to posts; front Dutch door step open!)
	# ---------------------------------------------------------
	var body := StaticBody3D.new()
	body.name = "BlacksmithExteriorCollider"
	body.collision_layer = 1
	body.collision_mask = 0
	var shapes: Array[Dictionary] = [
		{"sz": Vector3(3.84, 3.4, 3.18), "pos": Vector3(-0.95, 1.7, -2.61)},
		{"sz": Vector3(1.66, 4.0, 1.84), "pos": Vector3(1.85, 2.0, -3.05)},
		{"sz": Vector3(2.26, 2.2, 0.90), "pos": Vector3(1.70, 1.1, -1.78)},
		{"sz": Vector3(0.26, 2.0, 0.26), "pos": Vector3(0.64, 1.0, -0.28)},
		{"sz": Vector3(0.26, 2.0, 0.26), "pos": Vector3(2.72, 1.0, -0.28)},
	]
	for sh_d in shapes:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = sh_d["sz"] as Vector3
		cs.shape = sh
		cs.position = sh_d["pos"] as Vector3
		body.add_child(cs)
	add_child(body)


func _make_soft_glow_texture() -> ImageTexture:
	var sz: int = 32
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		var dy: float = (float(y) / float(sz - 1)) * 2.0 - 1.0
		for x in range(sz):
			var dx: float = (float(x) / float(sz - 1)) * 2.0 - 1.0
			var d: float = clampf(sqrt(dx * dx + dy * dy), 0.0, 1.0)
			var a: float = pow(1.0 - d, 2.2)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _add_soft_glow_quad(pos: Vector3, sz: Vector2, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = sz
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.albedo_texture = _make_soft_glow_texture()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _add_ext_sprite(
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


func _add_alpha_decal(fname: String, pos: Vector3, sz: Vector2, rot_deg: Vector3, alpha: float) -> void:
	var tex := _load_tex(PROP_DIR + fname)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = sz
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = Color(1.0, 1.0, 1.0, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _create_prism_mesh(width: float, height: float, depth: float) -> ArrayMesh:
	var hw: float = width * 0.5
	var hd: float = depth * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bl_f := Vector3(-hw, 0.0, hd)
	var br_f := Vector3(hw, 0.0, hd)
	var tp_f := Vector3(0.0, height, hd)
	var bl_b := Vector3(-hw, 0.0, -hd)
	var br_b := Vector3(hw, 0.0, -hd)
	var tp_b := Vector3(0.0, height, -hd)

	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(bl_f)
	st.set_uv(Vector2(width * 0.5, 1.0)); st.add_vertex(br_f)
	st.set_uv(Vector2(width * 0.25, 0.0)); st.add_vertex(tp_f)

	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(br_b)
	st.set_uv(Vector2(width * 0.5, 1.0)); st.add_vertex(bl_b)
	st.set_uv(Vector2(width * 0.25, 0.0)); st.add_vertex(tp_b)

	st.set_uv(Vector2(0, 1)); st.add_vertex(bl_b)
	st.set_uv(Vector2(0, 0)); st.add_vertex(tp_b)
	st.set_uv(Vector2(1, 0)); st.add_vertex(tp_f)
	st.set_uv(Vector2(0, 1)); st.add_vertex(bl_b)
	st.set_uv(Vector2(1, 0)); st.add_vertex(tp_f)
	st.set_uv(Vector2(1, 1)); st.add_vertex(bl_f)

	st.set_uv(Vector2(0, 1)); st.add_vertex(br_f)
	st.set_uv(Vector2(0, 0)); st.add_vertex(tp_f)
	st.set_uv(Vector2(1, 0)); st.add_vertex(tp_b)
	st.set_uv(Vector2(0, 1)); st.add_vertex(br_f)
	st.set_uv(Vector2(1, 0)); st.add_vertex(tp_b)
	st.set_uv(Vector2(1, 1)); st.add_vertex(br_b)

	st.generate_normals()
	return st.commit()


func _add_box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, shadow_mode: GeometryInstance3D.ShadowCastingSetting = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = shadow_mode
	add_child(mi)
	return mi
