extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"

# Blacksmith Forge (blacksmith) Tahap 11A — Interior Workshop Shell ONLY
# NO stairs, NO carpet, NO debug floor markers, NO loose props yet (reserved for Tahap 11B).
# Strict working-smithy palette: soot-black (#262424), iron-ash (#56534F),
# scorched brick (#5C3428), tarnished copper/bronze (#8C6239), charred oak (#5E4530).
# Ember-orange (#E86A1E) ONLY at fire hearth & rising spark quads.
# Strictly 3 shadowless OmniLight3D: L1 hearth, L2 dais/work center, L3 west wall/floor fill.

const ROOM_W := 10.80
const ROOM_D := 8.00
const HALF_W := ROOM_W * 0.5   # 5.40
const HALF_D := ROOM_D * 0.5   # 4.00
const WALL_H := 3.05
const WAINSCOT_H := 0.96

@onready var walk_bounds: Node = $WalkBounds
@onready var camera_config: Node = $CameraConfig

var _tex_cache: Dictionary = {}
var _sparks: Array[Dictionary] = []
var _beam_tex: ImageTexture = null
var _glow_tex: ImageTexture = null


func _ready() -> void:
	walk_bounds.set_meta(&"min_xz", Vector2(-4.82, -2.55))
	walk_bounds.set_meta(&"max_xz", Vector2(4.82, 3.55))

	camera_config.set_meta(&"min_cam", Vector2(-0.35, -0.35))
	camera_config.set_meta(&"max_cam", Vector2(0.35, 0.35))
	camera_config.set_meta(&"camera_offset", Vector3(0.0, 16.6, 35.6))
	camera_config.set_meta(&"look_offset", Vector3(0.0, 2.08, -0.58))

	_build_interior()


func _process(delta: float) -> void:
	for s in _sparks:
		var node: MeshInstance3D = s["node"] as MeshInstance3D
		var t: float = float(s["t"]) + delta * float(s["spd"])
		if t > 1.0:
			t -= 1.0
		s["t"] = t
		var bx: float = float(s["bx"])
		var bz: float = float(s["bz"])
		var sway: float = sin(t * TAU + float(s["phase"])) * float(s["amp"])
		node.position = Vector3(bx + sway, 0.72 + t * 1.48, bz)
		var sc: float = lerpf(1.0, 0.35, t)
		node.scale = Vector3(sc, sc, sc)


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
	explicit_uv: Vector2 = Vector2.ZERO
) -> StandardMaterial3D:
	var tex := _load_tex(TEX_DIR + fname)
	var uvs: Vector2 = explicit_uv if explicit_uv != Vector2.ZERO else BuildingStandards.uv_scale_for_surface(surf_w, surf_h, 64.0)
	var m := BuildingStandards.make_nearest_material(tex, null, tint, uvs, roughness, false, Color.BLACK, 0.0)
	m.metallic_specular = 0.0
	m.emission_enabled = false
	return m


func _mat_solid(col: Color, roughness: float = 0.88, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	m.metallic = metallic
	m.metallic_specular = 0.0 if metallic == 0.0 else 0.44
	return m


func _build_interior() -> void:
	# ~0.50-0.55 m staggered flagstones & fine soot-ashlar stone scale across BoxMesh faces
	var floor_stone := _mat_surf("floor_forge_flagstone.png", ROOM_W, ROOM_D, Color(0.86, 0.83, 0.80, 1.0), 0.96, Vector2(ROOM_W * 0.92, ROOM_D * 0.92))
	var floor_under := _mat_surf("stone_forge_soot.png", 2.0, 2.0, Color(0.38, 0.35, 0.33, 1.0), 0.98)
	var wall_stone_n := _mat_surf("stone_forge_soot.png", ROOM_W, WALL_H - WAINSCOT_H, Color(0.88, 0.85, 0.82, 1.0), 0.95, Vector2(ROOM_W * 0.90, (WALL_H - WAINSCOT_H) * 0.90))
	var wall_stone_s := _mat_surf("stone_forge_soot.png", ROOM_D, WALL_H - WAINSCOT_H, Color(0.92, 0.88, 0.84, 1.0), 0.95, Vector2(ROOM_D * 0.90, (WALL_H - WAINSCOT_H) * 0.90))
	var brick_n := _mat_surf("brick_forge_scorched.png", ROOM_W, WAINSCOT_H, Color(0.88, 0.78, 0.72, 1.0), 0.95, Vector2(ROOM_W * 0.95, WAINSCOT_H * 0.95))
	var brick_s := _mat_surf("brick_forge_scorched.png", ROOM_D, WAINSCOT_H, Color(0.90, 0.80, 0.74, 1.0), 0.95, Vector2(ROOM_D * 0.95, WAINSCOT_H * 0.95))
	var brick_hearth := _mat_surf("brick_forge_scorched.png", 2.6, 1.5, Color(0.88, 0.76, 0.70, 1.0), 0.94, Vector2(2.6, 1.5))
	var stone_hood := _mat_surf("stone_forge_soot.png", 2.4, 2.0, Color(0.76, 0.73, 0.70, 1.0), 0.96, Vector2(2.4, 1.6))
	var wood_charred := _mat_surf("wood_forge_charred.png", 2.0, 1.2, Color(1.06, 1.00, 0.94, 1.0), 0.92)
	var wood_plank := _mat_surf("wood_forge_charred.png", 2.0, 0.68, Color(1.16, 1.08, 0.98, 1.0), 0.92)
	var iron_mat := _mat_solid(Color(0.15, 0.14, 0.14, 1.0), 0.48, 0.68)
	var copper_mat := _mat_solid(Color(0.56, 0.39, 0.22, 1.0), 0.42, 0.56)
	var basalt_dais := _mat_solid(Color(0.24, 0.23, 0.22, 1.0), 0.86, 0.10)
	var firebox_dark := _mat_solid(Color(0.08, 0.07, 0.07, 1.0), 0.98, 0.0)
	var ember_mat := _mat_solid(Color(0.88, 0.36, 0.09, 1.0), 0.82, 0.0)
	ember_mat.emission_enabled = true
	ember_mat.emission = Color(0.95, 0.42, 0.10, 1.0)
	ember_mat.emission_energy_multiplier = 1.08

	var vent_glow := _mat_solid(Color(0.46, 0.48, 0.52, 1.0), 0.40, 0.10)
	vent_glow.emission_enabled = true
	vent_glow.emission = Color(0.58, 0.60, 0.64, 1.0)
	vent_glow.emission_energy_multiplier = 0.28

	# ---------------------------------------------------------
	# 1. FLOOR & CHARRED TIMBER EXIT THRESHOLD (NO carpet, NO stairs, NO debug boxes!)
	# ---------------------------------------------------------
	_add_box(Vector3(ROOM_W + 0.48, 0.32, ROOM_D + 0.48), Vector3(0.0, -0.26, 0.0), floor_under)
	_add_box(Vector3(ROOM_W, 0.16, ROOM_D), Vector3(0.0, -0.08, 0.0), floor_stone, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Heavy charred timber threshold plank w/ iron edge strip at exit (2.00 x 0.62 m)
	_add_box(Vector3(2.00, 0.024, 0.62), Vector3(0.0, 0.012, HALF_D - 0.31), wood_plank, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(2.04, 0.028, 0.05), Vector3(0.0, 0.014, HALF_D - 0.62), iron_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# ---------------------------------------------------------
	# 2. WALLS (SCORCHED BRICK WAINSCOT + SOOT IRON-ASH UPPER STONE + CHARRED BEAMS)
	# ---------------------------------------------------------
	var upper_h: float = WALL_H - WAINSCOT_H
	var upper_y: float = WAINSCOT_H + upper_h * 0.5
	# North wall
	_add_box(Vector3(ROOM_W, WAINSCOT_H, 0.24), Vector3(0.0, WAINSCOT_H * 0.5, -HALF_D - 0.10), brick_n)
	_add_box(Vector3(ROOM_W, upper_h, 0.24), Vector3(0.0, upper_y, -HALF_D - 0.10), wall_stone_n)
	_add_box(Vector3(ROOM_W + 0.16, 0.09, 0.28), Vector3(0.0, WAINSCOT_H, -HALF_D - 0.08), wood_charred)
	_add_box(Vector3(ROOM_W + 0.30, 0.18, 0.32), Vector3(0.0, WALL_H + 0.05, -HALF_D - 0.06), wood_charred)
	# West & East side walls (no hard diagonal shadow cutting across west floor!)
	for sx in [-1.0, 1.0]:
		var wx: float = sx * (HALF_W + 0.10)
		_add_box(Vector3(0.24, WAINSCOT_H, ROOM_D), Vector3(wx, WAINSCOT_H * 0.5, 0.0), brick_s, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(Vector3(0.24, upper_h, ROOM_D), Vector3(wx, upper_y, 0.0), wall_stone_s, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(Vector3(0.28, 0.09, ROOM_D + 0.10), Vector3(sx * (HALF_W + 0.08), WAINSCOT_H, 0.0), wood_charred, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(Vector3(0.32, 0.18, ROOM_D + 0.18), Vector3(sx * (HALF_W + 0.06), WALL_H + 0.05, 0.0), wood_charred, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# South low cutaway wall (0.44 m) leaving 2.00 m open exit centered at x = 0
	var side_seg_w: float = HALF_W - 1.00
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(side_seg_w, 0.44, 0.24), Vector3(sx * (1.00 + side_seg_w * 0.5), 0.22, HALF_D + 0.10), wall_stone_n)
		_add_box(Vector3(side_seg_w, 0.07, 0.28), Vector3(sx * (1.00 + side_seg_w * 0.5), 0.45, HALF_D + 0.09), wood_charred)

	# Heavy charred timber corner & wall pilasters + short side corbel brackets (clear sightline to forge hearth & Borin!)
	for px in [-5.30, -2.55, 2.55, 5.30]:
		_add_box(Vector3(0.22, WALL_H, 0.22), Vector3(px, WALL_H * 0.5, -HALF_D + 0.06), wood_charred)
	for pz in [-3.90, -0.35, 3.85]:
		for sx in [-1.0, 1.0]:
			_add_box(Vector3(0.22, WALL_H, 0.22), Vector3(sx * (HALF_W - 0.06), WALL_H * 0.5, pz), wood_charred)
	for tz in [-2.05, 1.65]:
		for sx in [-1.0, 1.0]:
			_add_box(Vector3(0.88, 0.16, 0.18), Vector3(sx * (HALF_W - 0.46), WALL_H - 0.04, tz), wood_charred, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# ---------------------------------------------------------
	# 3. IRON-GRATED SIDE VENTS + SOFT NEUTRAL-COOL LIGHT STRIPS (keeps side walls legible!)
	# ---------------------------------------------------------
	for vz in [-1.20, 1.35]:
		_add_iron_vent(Vector3(-HALF_W + 0.02, 1.56, vz), 90.0, wood_charred, iron_mat, vent_glow)
		_add_soft_beam(Vector3(-HALF_W + 1.02, 1.18, vz), Vector2(1.18, 2.15), Vector3(0.0, 90.0, 34.0), Color(0.68, 0.72, 0.76, 0.13))
	for vz in [-0.35, 1.75]:
		_add_iron_vent(Vector3(HALF_W - 0.02, 1.56, vz), -90.0, wood_charred, iron_mat, vent_glow)
		_add_soft_beam(Vector3(HALF_W - 1.02, 1.18, vz), Vector2(1.18, 2.15), Vector3(0.0, -90.0, -34.0), Color(0.68, 0.72, 0.76, 0.12))

	# ---------------------------------------------------------
	# 4. MASSIVE CENTRAL-REAR STONE FORGE HEARTH & TAPERED SMOKE HOOD (x = -0.55, z = -3.62)
	# ---------------------------------------------------------
	_build_forge_hearth(Vector3(-0.55, 0.0, -3.50), brick_hearth, stone_hood, wood_charred, iron_mat, copper_mat, firebox_dark, ember_mat)

	# ---------------------------------------------------------
	# 5. LOW OCTAGONAL DARK BASALT ENHANCE DAIS (x = +1.15, z = +0.25, r = 0.88, h = 0.10)
	# Reserved slot for Tahap 11B Rune-Carved Glowing Enhance Anvil!
	# ---------------------------------------------------------
	_build_enhance_dais(Vector3(1.15, 0.0, 0.25), basalt_dais, copper_mat, iron_mat)

	# ---------------------------------------------------------
	# 6. STRICT 3 SHADOWLESS OMNILIGHT3Ds (L1 hearth, L2 dais/work center, L3 west wall/floor fill)
	# ---------------------------------------------------------
	add_child(BuildingStandards.configure_shadowless_omni(
		Vector3(-0.55, 1.55, -2.25),
		Color(1.0, 0.62, 0.28, 1.0),
		1.42,
		7.8,
		1.15
	))
	add_child(BuildingStandards.configure_shadowless_omni(
		Vector3(0.65, 2.50, 0.45),
		Color(0.95, 0.88, 0.78, 1.0),
		1.06,
		9.6,
		1.10
	))
	add_child(BuildingStandards.configure_shadowless_omni(
		Vector3(-3.20, 2.35, 0.35),
		Color(0.86, 0.84, 0.82, 1.0),
		1.06,
		9.2,
		1.12
	))


func _build_forge_hearth(
	pos: Vector3,
	brick_hearth: Material,
	stone_hood: Material,
	wood_charred: Material,
	iron_mat: Material,
	copper_mat: Material,
	firebox_dark: Material,
	ember_mat: Material
) -> void:
	# Lower stone hearth base & glowing coal bed table (2.60 x 0.72 x 1.08 m)
	_add_box(Vector3(2.60, 0.72, 1.08), pos + Vector3(0.0, 0.36, 0.02), brick_hearth)
	_add_box(Vector3(2.72, 0.09, 1.18), pos + Vector3(0.0, 0.74, 0.04), iron_mat)
	# Recessed arched coal chamber backing & side piers
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(0.56, 0.96, 0.86), pos + Vector3(sx * 0.98, 1.24, -0.06), brick_hearth)
	_add_box(Vector3(1.50, 0.98, 0.24), pos + Vector3(0.0, 1.24, -0.34), firebox_dark)
	# Tapered heavy stone & iron smoke hood reaching ceiling (3.05 m)
	_add_box(Vector3(2.58, 0.42, 1.04), pos + Vector3(0.0, 1.92, 0.0), stone_hood)
	_add_box(Vector3(1.94, 0.46, 0.88), pos + Vector3(0.0, 2.36, -0.06), stone_hood)
	_add_box(Vector3(1.42, 0.50, 0.74), pos + Vector3(0.0, 2.82, -0.10), stone_hood)
	# Heavy iron bands & subtle copper rivet studs across hood
	_add_box(Vector3(2.64, 0.09, 1.08), pos + Vector3(0.0, 1.72, 0.0), iron_mat)
	_add_box(Vector3(2.00, 0.08, 0.92), pos + Vector3(0.0, 2.15, -0.06), iron_mat)
	for rx in [-1.12, -0.56, 0.0, 0.56, 1.12]:
		_add_box(Vector3(0.06, 0.06, 0.05), pos + Vector3(rx, 1.72, 0.55), copper_mat)
	# Wood ash ledge rail slightly below front edge (asymmetric wear)
	_add_box(Vector3(2.26, 0.07, 0.08), pos + Vector3(-0.08, 0.70, 0.62), wood_charred)

	# Ember coal bed + LayeredOrganicFlame + soft additive glow halo (NO extra OmniLight!)
	_add_box(Vector3(1.26, 0.12, 0.54), pos + Vector3(0.0, 0.82, 0.06), ember_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var flame := LayeredOrganicFlame.new()
	flame.configure(0.92, 0.86, 0.36, false, null, 0.0)
	flame.position = pos + Vector3(0.0, 0.88, 0.06)
	add_child(flame)
	_add_soft_glow_quad(pos + Vector3(0.0, 1.24, 0.54), Vector2(2.25, 1.55), Color(0.96, 0.45, 0.12, 0.18))

	# 8 lightweight animated rising ember spark quads (zero extra OmniLight!)
	var spark_mat := StandardMaterial3D.new()
	spark_mat.albedo_color = Color(1.0, 0.62, 0.22, 0.90)
	spark_mat.emission_enabled = true
	spark_mat.emission = Color(1.0, 0.54, 0.16, 1.0)
	spark_mat.emission_energy_multiplier = 1.4
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	for i in range(8):
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.055, 0.055)
		mi.mesh = q
		mi.material_override = spark_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bx: float = pos.x + lerpf(-0.52, 0.52, float(i) / 7.0)
		var bz: float = pos.z + 0.10 + sin(float(i) * 1.7) * 0.12
		mi.position = Vector3(bx, 0.95, bz)
		add_child(mi)
		_sparks.append({
			"node": mi,
			"bx": bx,
			"bz": bz,
			"t": fmod(float(i) * 0.17, 1.0),
			"spd": 0.40 + float(i % 3) * 0.14,
			"phase": float(i) * 1.1,
			"amp": 0.08 + float(i % 2) * 0.05,
		})

	_add_collider(Vector3(2.68, 2.4, 1.16), pos + Vector3(0.0, 1.2, 0.02))


func _build_enhance_dais(pos: Vector3, basalt_mat: Material, copper_mat: Material, iron_mat: Material) -> void:
	# Low octagonal dark basalt plinth (r = 0.88 m, h = 0.10 m) — walkable around & clearly reserved for 11B Rune Anvil
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.88
	cyl.bottom_radius = 0.94
	cyl.height = 0.10
	cyl.radial_segments = 8
	var mi := MeshInstance3D.new()
	mi.mesh = cyl
	mi.material_override = basalt_mat
	mi.position = pos + Vector3(0.0, 0.05, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

	# Tarnished copper rim ring & subtle corner rivets
	var rim := CylinderMesh.new()
	rim.top_radius = 0.90
	rim.bottom_radius = 0.92
	rim.height = 0.028
	rim.radial_segments = 8
	var rim_mi := MeshInstance3D.new()
	rim_mi.mesh = rim
	rim_mi.material_override = copper_mat
	rim_mi.position = pos + Vector3(0.0, 0.088, 0.0)
	rim_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rim_mi)

	# Thin inset iron pad marking exact anvil mount footprint
	var pad := CylinderMesh.new()
	pad.top_radius = 0.81
	pad.bottom_radius = 0.81
	pad.height = 0.022
	pad.radial_segments = 8
	var pad_mi := MeshInstance3D.new()
	pad_mi.mesh = pad
	pad_mi.material_override = basalt_mat
	pad_mi.position = pos + Vector3(0.0, 0.098, 0.0)
	pad_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pad_mi)

	for i in range(8):
		var ang: float = float(i) * (TAU / 8.0) + PI / 8.0
		_add_box(Vector3(0.05, 0.025, 0.05), pos + Vector3(cos(ang) * 0.84, 0.105, sin(ang) * 0.84), iron_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _add_iron_vent(pos: Vector3, yaw_deg: float, wood_mat: Material, iron_mat: Material, glow_mat: Material) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	add_child(holder)
	_add_box_to(holder, Vector3(0.92, 0.72, 0.10), Vector3(0.0, 0.0, 0.02), wood_mat)
	_add_box_to(holder, Vector3(0.74, 0.56, 0.04), Vector3(0.0, 0.0, 0.05), glow_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for bx in [-0.22, 0.0, 0.22]:
		_add_box_to(holder, Vector3(0.04, 0.58, 0.06), Vector3(bx, 0.0, 0.07), iron_mat)
	_add_box_to(holder, Vector3(0.76, 0.04, 0.06), Vector3(0.0, 0.0, 0.07), iron_mat)


func _get_beam_tex() -> ImageTexture:
	if _beam_tex != null:
		return _beam_tex
	var w: int = 32
	var h: int = 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var v: float = float(y) / float(h - 1)
		var y_fade: float = pow(1.0 - v, 1.35) * smoothstep(0.0, 0.14, v)
		for x in range(w):
			var u: float = (float(x) / float(w - 1)) * 2.0 - 1.0
			var x_fade: float = maxf(0.0, cos(u * PI * 0.5))
			x_fade = x_fade * x_fade
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(x_fade * y_fade, 0.0, 1.0)))
	_beam_tex = ImageTexture.create_from_image(img)
	return _beam_tex


func _get_glow_tex() -> ImageTexture:
	if _glow_tex != null:
		return _glow_tex
	var sz: int = 32
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		var dy: float = (float(y) / float(sz - 1)) * 2.0 - 1.0
		for x in range(sz):
			var dx: float = (float(x) / float(sz - 1)) * 2.0 - 1.0
			var d: float = clampf(sqrt(dx * dx + dy * dy), 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, pow(1.0 - d, 2.2)))
	_glow_tex = ImageTexture.create_from_image(img)
	return _glow_tex


func _add_soft_beam(pos: Vector3, sz: Vector2, rot_deg: Vector3, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = sz
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.albedo_texture = _get_beam_tex()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _add_soft_glow_quad(pos: Vector3, sz: Vector2, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = sz
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.albedo_texture = _get_glow_tex()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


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


func _add_box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, shadow_mode: GeometryInstance3D.ShadowCastingSetting = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	return _add_box_to(self, size, pos, mat, rot_deg, shadow_mode)


func _add_box_to(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, shadow_mode: GeometryInstance3D.ShadowCastingSetting = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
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
