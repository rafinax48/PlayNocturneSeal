extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const PROP_DIR := "res://assets/buildings/props/"

# Blacksmith Forge (blacksmith) Tahap 11B — Shell Fixes #1–#4 + Unique Smithy Props (0% reuse)
# Shell Fixes:
#  #1 Workshop Zoning: stone forge pit apron + low flank guard rails, SW brick/timber half-wall partition
#     (north gap 2.45m, south gap 1.65m >= 1.50m!), and NE recessed ingot storage alcove.
#  #2 Rune-Inlaid Enhance Dais: two-tier basalt octagon topped w/ glowing copper-gold rune ring texture,
#     4 bronze corner studs, additive floor halo, and hero glowing rune-carved Enhance Anvil!
#  #3 Softened Left-Floor Shadows: SHADOW_CASTING_SETTING_OFF on West pilasters, corbels & vent frames.
#  #4 Brightened West Wall: soft neutral-warm additive wall-wash + tool rack + tuned L3 (strictly 3 OmniLight3Ds!).
# NO stairs, NO carpet, NO debug floor markers. Ember-orange ONLY at fire points & rune accents.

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
	var wall_stone_s := _mat_surf("stone_forge_soot.png", ROOM_D, WALL_H - WAINSCOT_H, Color(0.95, 0.91, 0.87, 1.0), 0.95, Vector2(ROOM_D * 0.90, (WALL_H - WAINSCOT_H) * 0.90))
	var brick_n := _mat_surf("brick_forge_scorched.png", ROOM_W, WAINSCOT_H, Color(0.88, 0.78, 0.72, 1.0), 0.95, Vector2(ROOM_W * 0.95, WAINSCOT_H * 0.95))
	var brick_s := _mat_surf("brick_forge_scorched.png", ROOM_D, WAINSCOT_H, Color(0.92, 0.82, 0.76, 1.0), 0.95, Vector2(ROOM_D * 0.95, WAINSCOT_H * 0.95))
	var brick_hearth := _mat_surf("brick_forge_scorched.png", 2.6, 1.5, Color(0.88, 0.76, 0.70, 1.0), 0.94, Vector2(2.6, 1.5))
	var brick_zone := _mat_surf("brick_forge_scorched.png", 1.9, 1.1, Color(0.86, 0.74, 0.68, 1.0), 0.95, Vector2(2.2, 1.1))
	var stone_hood := _mat_surf("stone_forge_soot.png", 2.4, 2.0, Color(0.76, 0.73, 0.70, 1.0), 0.96, Vector2(2.4, 1.6))
	var stone_apron := _mat_surf("stone_forge_soot.png", 3.5, 1.2, Color(0.68, 0.65, 0.62, 1.0), 0.96, Vector2(3.5, 1.2))
	var wood_charred := _mat_surf("wood_forge_charred.png", 2.0, 1.2, Color(1.06, 1.00, 0.94, 1.0), 0.92)
	var wood_plank := _mat_surf("wood_forge_charred.png", 2.0, 0.68, Color(1.16, 1.08, 0.98, 1.0), 0.92)
	var iron_mat := _mat_solid(Color(0.15, 0.14, 0.14, 1.0), 0.48, 0.68)
	var copper_mat := _mat_solid(Color(0.62, 0.44, 0.24, 1.0), 0.40, 0.60)
	var basalt_dais := _mat_solid(Color(0.22, 0.21, 0.20, 1.0), 0.86, 0.12)
	var firebox_dark := _mat_solid(Color(0.08, 0.07, 0.07, 1.0), 0.98, 0.0)
	var ember_mat := _mat_solid(Color(0.88, 0.36, 0.09, 1.0), 0.82, 0.0)
	ember_mat.emission_enabled = true
	ember_mat.emission = Color(0.95, 0.42, 0.10, 1.0)
	ember_mat.emission_energy_multiplier = 1.08

	var vent_glow := _mat_solid(Color(0.50, 0.52, 0.56, 1.0), 0.40, 0.10)
	vent_glow.emission_enabled = true
	vent_glow.emission = Color(0.64, 0.66, 0.70, 1.0)
	vent_glow.emission_energy_multiplier = 0.32

	# ---------------------------------------------------------
	# 1. FLOOR & CHARRED TIMBER EXIT THRESHOLD (NO carpet, NO stairs, NO debug boxes!)
	# ---------------------------------------------------------
	_add_box(Vector3(ROOM_W + 0.48, 0.32, ROOM_D + 0.48), Vector3(0.0, -0.26, 0.0), floor_under)
	_add_box(Vector3(ROOM_W, 0.16, ROOM_D), Vector3(0.0, -0.08, 0.0), floor_stone, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Heavy charred timber threshold plank w/ iron edge strip at exit (2.00 x 0.62 m)
	_add_box(Vector3(2.00, 0.024, 0.62), Vector3(0.0, 0.012, HALF_D - 0.31), wood_plank, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(2.04, 0.028, 0.05), Vector3(0.0, 0.014, HALF_D - 0.62), iron_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# ---------------------------------------------------------
	# 2. WALLS (SCORCHED BRICK WAINSCOT + SOOT IRON-ASH UPPER STONE + SOFTENED WEST SHADOWS)
	# ---------------------------------------------------------
	var upper_h: float = WALL_H - WAINSCOT_H
	var upper_y: float = WAINSCOT_H + upper_h * 0.5
	# North wall
	_add_box(Vector3(ROOM_W, WAINSCOT_H, 0.24), Vector3(0.0, WAINSCOT_H * 0.5, -HALF_D - 0.10), brick_n)
	_add_box(Vector3(ROOM_W, upper_h, 0.24), Vector3(0.0, upper_y, -HALF_D - 0.10), wall_stone_n)
	_add_box(Vector3(ROOM_W + 0.16, 0.09, 0.28), Vector3(0.0, WAINSCOT_H, -HALF_D - 0.08), wood_charred)
	_add_box(Vector3(ROOM_W + 0.30, 0.18, 0.32), Vector3(0.0, WALL_H + 0.05, -HALF_D - 0.06), wood_charred)
	# West & East side walls (shadows OFF on side geometry — Fix #3!)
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

	# Heavy charred timber corner & wall pilasters + short side corbel brackets
	# Fix #3: SHADOW_CASTING_SETTING_OFF on West pilasters & corbels eliminates hard diagonal floor bars!
	for px in [-5.30, -2.55, 2.55, 5.30]:
		var sh_m := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if px < 0.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_add_box(Vector3(0.22, WALL_H, 0.22), Vector3(px, WALL_H * 0.5, -HALF_D + 0.06), wood_charred, Vector3.ZERO, sh_m)
	for pz in [-3.90, -0.35, 3.85]:
		for sx in [-1.0, 1.0]:
			var sh_p := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if sx < 0.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			_add_box(Vector3(0.22, WALL_H, 0.22), Vector3(sx * (HALF_W - 0.06), WALL_H * 0.5, pz), wood_charred, Vector3.ZERO, sh_p)
	for tz in [-2.05, 1.65]:
		for sx in [-1.0, 1.0]:
			_add_box(Vector3(0.88, 0.16, 0.18), Vector3(sx * (HALF_W - 0.46), WALL_H - 0.04, tz), wood_charred, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# ---------------------------------------------------------
	# 3. IRON-GRATED SIDE VENTS + ADDITIVE LIGHT WASH (Fix #3 & #4!)
	# ---------------------------------------------------------
	for vz in [-1.20, 1.35]:
		_add_iron_vent(Vector3(-HALF_W + 0.02, 1.56, vz), 90.0, wood_charred, iron_mat, vent_glow, false)
		_add_soft_beam(Vector3(-HALF_W + 1.15, 1.18, vz), Vector2(1.42, 2.25), Vector3(0.0, 90.0, 34.0), Color(0.76, 0.78, 0.82, 0.15))
	# Dedicated wide soft wall-wash grazing the illuminated West tool-rack bay (NO extra OmniLight!)
	_add_soft_glow_quad(Vector3(-HALF_W + 0.22, 1.55, 0.15), Vector2(3.60, 2.55), Color(0.92, 0.88, 0.82, 0.15), Vector3(0.0, 90.0, 0.0))

	for vz in [-0.35, 1.75]:
		_add_iron_vent(Vector3(HALF_W - 0.02, 1.56, vz), -90.0, wood_charred, iron_mat, vent_glow, true)
		_add_soft_beam(Vector3(HALF_W - 1.02, 1.18, vz), Vector2(1.18, 2.15), Vector3(0.0, -90.0, -34.0), Color(0.68, 0.72, 0.76, 0.12))

	# ---------------------------------------------------------
	# 4. WORKSHOP ZONING & PARTITIONS (Fix #1 — breaks open box, walkways >= 1.50 m!)
	# ---------------------------------------------------------
	_build_workshop_zones(stone_apron, brick_zone, wood_charred, iron_mat, copper_mat)

	# ---------------------------------------------------------
	# 5. MASSIVE CENTRAL-REAR STONE FORGE HEARTH & TAPERED SMOKE HOOD (x = -0.55, z = -3.50)
	# ---------------------------------------------------------
	_build_forge_hearth(Vector3(-0.55, 0.0, -3.50), brick_hearth, stone_hood, wood_charred, iron_mat, copper_mat, firebox_dark, ember_mat)

	# ---------------------------------------------------------
	# 6. RUNE-INLAID OCTAGONAL ENHANCE DAIS (Fix #2 — hero focal point!)
	# ---------------------------------------------------------
	_build_enhance_dais(Vector3(1.05, 0.0, 0.35), basalt_dais, copper_mat, iron_mat)

	# ---------------------------------------------------------
	# 7. UNIQUE INTERIOR SMITHY PROPS & READABLE CHARCOAL DUST (Tahap 13D-2 — denser front half!)
	# ---------------------------------------------------------
	# Hero glowing rune-carved Enhance Anvil centered on dais (enlarged for strong hero presence!)
	_add_prop_sprite("prop_forge_enhance_anvil.png", Vector3(1.05, 0.11, 0.35), 1.38, "bottom", Color(1.05, 1.00, 0.94, 1.0))
	_add_soft_glow_quad(Vector3(1.05, 0.68, 0.45), Vector2(1.36, 1.10), Color(0.98, 0.66, 0.24, 0.20))
	_add_collider(Vector3(0.86, 1.0, 0.68), Vector3(1.05, 0.50, 0.35))

	# NW working smithing triangle (bellows feeding hearth, enlarged work anvil, steaming slack tub)
	_add_prop_sprite("prop_forge_bellows.png", Vector3(-2.95, 0.0, -3.15), 1.24, "bottom", Color(0.94, 0.90, 0.86, 1.0))
	_add_collider(Vector3(1.00, 0.90, 0.80), Vector3(-2.95, 0.45, -3.15))

	_add_prop_sprite("prop_forge_anvil_work.png", Vector3(-3.25, 0.0, -1.55), 1.18, "bottom", Color(0.95, 0.92, 0.90, 1.0))
	_add_collider(Vector3(0.82, 0.85, 0.72), Vector3(-3.25, 0.425, -1.55))

	_add_prop_sprite("prop_forge_slack_tub.png", Vector3(-4.40, 0.0, -1.95), 1.04, "bottom", Color(0.92, 0.90, 0.88, 1.0))
	_add_collider(Vector3(0.76, 0.80, 0.76), Vector3(-4.40, 0.40, -1.95))

	# SW grinding & tool bay (enlarged & tightened behind anchored brick partition!)
	_add_prop_sprite("prop_forge_grindstone.png", Vector3(-3.92, 0.0, 1.72), 1.26, "bottom", Color(0.96, 0.94, 0.92, 1.0))
	_add_collider(Vector3(0.96, 0.95, 0.78), Vector3(-3.92, 0.475, 1.72))

	# Straightened front-facing wall tool rack on north stone bay right of hearth (clear of HUD & no 90-deg west-wall skew!)
	_add_prop_sprite("prop_forge_tool_rack.png", Vector3(1.88, 1.76, -3.86), 1.04, "center", Color(0.98, 0.95, 0.90, 1.0))

	var crate_sw := _add_prop_sprite("prop_forge_scrap_crate.png", Vector3(-4.26, 0.0, 3.04), 1.10, "bottom", Color(0.90, 0.87, 0.84, 1.0))
	crate_sw.flip_h = true
	_add_collider(Vector3(0.92, 0.88, 0.84), Vector3(-4.26, 0.44, 3.04))

	_add_prop_sprite("prop_forge_slack_tub.png", Vector3(-3.16, 0.0, 3.16), 1.02, "bottom", Color(0.90, 0.88, 0.86, 1.0))
	_add_collider(Vector3(0.76, 0.80, 0.76), Vector3(-3.16, 0.40, 3.16))

	# NE recessed ingot alcove + denser front-right work supply cluster (existing props enlarged & tightened!)
	_add_prop_sprite("prop_forge_ingot_stacks.png", Vector3(4.35, 0.07, -2.65), 1.08, "bottom", Color(0.96, 0.93, 0.90, 1.0))
	_add_collider(Vector3(0.95, 0.85, 0.85), Vector3(4.35, 0.45, -2.65))

	_add_prop_sprite("prop_forge_scrap_crate.png", Vector3(4.45, 0.07, -1.45), 1.04, "bottom", Color(0.92, 0.88, 0.84, 1.0))
	_add_collider(Vector3(0.85, 0.80, 0.80), Vector3(4.45, 0.40, -1.45))

	# Front-right dense work cluster (ingot pallet, quench tub & scrap crate — keeps >= 1.85 m aisle to Enhance Dais!)
	_add_prop_sprite("prop_forge_scrap_crate.png", Vector3(4.34, 0.0, 1.28), 1.06, "bottom", Color(0.92, 0.88, 0.84, 1.0))
	_add_collider(Vector3(0.88, 0.85, 0.82), Vector3(4.34, 0.425, 1.28))

	var fr_ingots := _add_prop_sprite("prop_forge_ingot_stacks.png", Vector3(4.22, 0.0, 2.58), 1.14, "bottom", Color(0.96, 0.93, 0.90, 1.0))
	fr_ingots.flip_h = true
	_add_collider(Vector3(0.98, 0.90, 0.86), Vector3(4.22, 0.45, 2.58))

	_add_prop_sprite("prop_forge_slack_tub.png", Vector3(3.12, 0.0, 3.06), 1.06, "bottom", Color(0.92, 0.90, 0.88, 1.0))
	_add_collider(Vector3(0.78, 0.82, 0.78), Vector3(3.12, 0.41, 3.06))

	# Rear wall smithy plaques (asymmetric, fully clear of top HUD)
	_add_prop_sprite("sign_forge_anvil.png", Vector3(3.10, 1.98, -3.86), 0.76, "center", Color(0.92, 0.90, 0.86, 1.0))
	_add_prop_sprite("prop_forge_horseshoes.png", Vector3(-3.80, 1.66, -3.86), 0.62, "center", Color(0.92, 0.90, 0.86, 1.0))

	# Clearly readable dark charcoal soot patches + scattered 3D matte coal chunks on flagstones!
	_add_floor_decal("prop_forge_charcoal_decal.png", Vector3(-0.62, 0.088, -2.42), Vector2(2.10, 1.38), 0.92)
	_add_floor_decal("prop_forge_charcoal_decal.png", Vector3(-3.12, 0.016, -1.25), Vector2(1.85, 1.35), 0.86)
	_add_floor_decal("prop_forge_charcoal_decal.png", Vector3(-0.75, 0.016, 0.85), Vector2(1.90, 1.40), 0.78)
	_add_floor_decal("prop_forge_charcoal_decal.png", Vector3(-3.55, 0.016, 2.35), Vector2(1.65, 1.25), 0.80)
	_add_charcoal_lumps()
	# Tahap 15A anti-slop wear: heat-crack seam on stone apron + leaning 3D iron tongs against hearth rail
	var crack_mat := _mat_solid(Color(0.08, 0.08, 0.09, 1.0), 0.98)
	_add_box(Vector3(0.62, 0.014, 0.032), Vector3(-0.98, 0.088, -2.26), crack_mat, Vector3(0.0, 19.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.32, 0.014, 0.026), Vector3(-0.76, 0.088, -2.18), crack_mat, Vector3(0.0, -32.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.04, 0.62, 0.03), Vector3(-2.06, 0.34, -2.38), iron_mat, Vector3(14.0, 10.0, -18.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.035, 0.56, 0.03), Vector3(-2.01, 0.32, -2.36), iron_mat, Vector3(12.0, 10.0, -12.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# ---------------------------------------------------------
	# 8. STRICT 3 SHADOWLESS OMNILIGHT3Ds (L1 hearth, L2 dais/Borin, L3 west wall/grinding bay)
	# ---------------------------------------------------------
	add_child(BuildingStandards.configure_shadowless_omni(
		Vector3(-0.55, 1.55, -2.25),
		Color(1.0, 0.62, 0.28, 1.0),
		1.45,
		7.8,
		1.15
	))
	add_child(BuildingStandards.configure_shadowless_omni(
		Vector3(1.05, 2.35, 0.35),
		Color(0.96, 0.88, 0.74, 1.0),
		1.10,
		9.4,
		1.10
	))
	add_child(BuildingStandards.configure_shadowless_omni(
		Vector3(-3.45, 2.25, 0.45),
		Color(0.90, 0.87, 0.84, 1.0),
		1.18,
		9.6,
		1.08
	))


func _build_workshop_zones(stone_apron: Material, brick_zone: Material, wood_charred: Material, iron_mat: Material, copper_mat: Material) -> void:
	# (a) Hearth pit stone apron + low flank guard rails (front work mouth stays wide open!)
	_add_box(Vector3(3.50, 0.08, 1.15), Vector3(-0.55, 0.04, -2.58), stone_apron, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for gx in [-2.25, 1.15]:
		_add_box(Vector3(0.22, 0.42, 1.18), Vector3(gx, 0.21, -2.76), brick_zone)
		_add_box(Vector3(0.26, 0.06, 1.24), Vector3(gx, 0.45, -2.76), iron_mat)
		_add_box(Vector3(0.08, 0.14, 0.08), Vector3(gx, 0.52, -2.20), iron_mat)
		_add_box(Vector3(0.06, 0.06, 0.06), Vector3(gx, 0.58, -2.20), copper_mat)
		_add_collider(Vector3(0.28, 0.70, 1.24), Vector3(gx, 0.35, -2.76))

	# (b) Southwest brick-and-timber half-wall partition ANCHORED to south wall + full-height timber tie post!
	# Extends cleanly from south wall (z = +3.96) to north timber post (z = +1.15); north bay opening is 2.35 m wide!
	_add_box(Vector3(0.28, 1.04, 2.82), Vector3(-2.30, 0.52, 2.55), brick_zone, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.34, 0.08, 2.88), Vector3(-2.30, 1.08, 2.55), wood_charred, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Full-height structural timber column at north end + horizontal overhead tie-beam anchored into west wall!
	_add_box(Vector3(0.26, WALL_H, 0.26), Vector3(-2.30, WALL_H * 0.5, 1.15), wood_charred, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(3.16, 0.18, 0.22), Vector3(-3.82, WALL_H - 0.12, 1.15), wood_charred, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Short diagonal knee brace connecting timber column to overhead tie-beam
	_add_box(Vector3(0.14, 0.72, 0.14), Vector3(-2.56, WALL_H - 0.42, 1.15), wood_charred, Vector3(0.0, 0.0, -45.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# South end engaged pier tying directly into south cutaway wall
	_add_box(Vector3(0.30, 1.14, 0.26), Vector3(-2.30, 0.57, 3.92), wood_charred, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_collider(Vector3(0.34, 1.20, 2.88), Vector3(-2.30, 0.60, 2.55))

	# (c) Northeast recessed ingot storage alcove (framing brick/timber piers + lintel + low curb)
	for pz in [-3.35, -0.85]:
		_add_box(Vector3(0.42, 2.66, 0.34), Vector3(4.95, 1.33, pz), brick_zone)
		_add_box(Vector3(0.46, 0.12, 0.38), Vector3(4.95, 2.58, pz), wood_charred)
	_add_box(Vector3(0.90, 0.18, 2.68), Vector3(4.95, 2.65, -2.10), wood_charred, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(1.85, 0.07, 2.50), Vector3(4.42, 0.035, -2.10), stone_apron, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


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
	_add_box(Vector3(2.60, 0.72, 1.08), pos + Vector3(0.0, 0.36, 0.02), brick_hearth)
	_add_box(Vector3(2.72, 0.09, 1.18), pos + Vector3(0.0, 0.74, 0.04), iron_mat)
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(0.56, 0.96, 0.86), pos + Vector3(sx * 0.98, 1.24, -0.06), brick_hearth)
	_add_box(Vector3(1.50, 0.98, 0.24), pos + Vector3(0.0, 1.24, -0.34), firebox_dark)
	_add_box(Vector3(2.58, 0.42, 1.04), pos + Vector3(0.0, 1.92, 0.0), stone_hood)
	_add_box(Vector3(1.94, 0.46, 0.88), pos + Vector3(0.0, 2.36, -0.06), stone_hood)
	_add_box(Vector3(1.42, 0.50, 0.74), pos + Vector3(0.0, 2.82, -0.10), stone_hood)
	_add_box(Vector3(2.64, 0.09, 1.08), pos + Vector3(0.0, 1.72, 0.0), iron_mat)
	_add_box(Vector3(2.00, 0.08, 0.92), pos + Vector3(0.0, 2.15, -0.06), iron_mat)
	for rx in [-1.12, -0.56, 0.0, 0.56, 1.12]:
		_add_box(Vector3(0.06, 0.06, 0.05), pos + Vector3(rx, 1.72, 0.55), copper_mat)
	_add_box(Vector3(2.26, 0.07, 0.08), pos + Vector3(-0.08, 0.70, 0.62), wood_charred)

	_add_box(Vector3(1.26, 0.12, 0.54), pos + Vector3(0.0, 0.82, 0.06), ember_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var flame := LayeredOrganicFlame.new()
	flame.configure(0.92, 0.86, 0.36, false, null, 0.0)
	flame.position = pos + Vector3(0.0, 0.88, 0.06)
	add_child(flame)
	_add_soft_glow_quad(pos + Vector3(0.0, 1.24, 0.54), Vector2(2.25, 1.55), Color(0.96, 0.45, 0.12, 0.18))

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


func _build_enhance_dais(pos: Vector3, basalt_mat: Material, copper_mat: Material, _iron_mat: Material) -> void:
	# Fix #2: Two-tier octagonal basalt plinth inlaid w/ glowing copper-gold rune circle texture!
	var tier1 := CylinderMesh.new()
	tier1.top_radius = 1.02
	tier1.bottom_radius = 1.08
	tier1.height = 0.07
	tier1.radial_segments = 8
	var t1_mi := MeshInstance3D.new()
	t1_mi.mesh = tier1
	t1_mi.material_override = basalt_mat
	t1_mi.position = pos + Vector3(0.0, 0.035, 0.0)
	t1_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(t1_mi)

	var tier2 := CylinderMesh.new()
	tier2.top_radius = 0.86
	tier2.bottom_radius = 0.90
	tier2.height = 0.055
	tier2.radial_segments = 8
	var t2_mi := MeshInstance3D.new()
	t2_mi.mesh = tier2
	t2_mi.material_override = copper_mat
	t2_mi.position = pos + Vector3(0.0, 0.082, 0.0)
	t2_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(t2_mi)

	# Glowing 1x1 inlaid rune ring slab seated right on tier2
	var rune_tex := _load_tex(TEX_DIR + "dais_forge_rune_ring.png")
	var rune_mat := StandardMaterial3D.new()
	rune_mat.albedo_texture = rune_tex
	rune_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	rune_mat.emission_enabled = true
	rune_mat.emission_texture = rune_tex
	rune_mat.emission_energy_multiplier = 0.42
	rune_mat.roughness = 0.72
	rune_mat.metallic = 0.25
	var rune_disc := CylinderMesh.new()
	rune_disc.top_radius = 0.82
	rune_disc.bottom_radius = 0.82
	rune_disc.height = 0.02
	rune_disc.radial_segments = 8
	# Flat UV-mapped circular quad gives razor-sharp 1x1 rune alignment
	var rq := QuadMesh.new()
	rq.size = Vector2(1.56, 1.56)
	var rq_mi := MeshInstance3D.new()
	rq_mi.mesh = rq
	rq_mi.material_override = rune_mat
	rq_mi.position = pos + Vector3(0.0, 0.114, 0.0)
	rq_mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	rq_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rq_mi)
	var _unused_disc: Mesh = rune_disc

	# 4 low angled corner bronze rune studs
	var stud_glow := _mat_solid(Color(0.95, 0.68, 0.28, 1.0), 0.35, 0.4)
	stud_glow.emission_enabled = true
	stud_glow.emission = Color(0.96, 0.64, 0.22, 1.0)
	stud_glow.emission_energy_multiplier = 0.65
	for i in range(4):
		var ang: float = float(i) * (TAU / 4.0) + PI * 0.25
		var sp := pos + Vector3(cos(ang) * 0.92, 0.11, sin(ang) * 0.92)
		_add_box(Vector3(0.11, 0.14, 0.11), sp, copper_mat, Vector3(0.0, rad_to_deg(-ang), 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(Vector3(0.06, 0.05, 0.06), sp + Vector3(0.0, 0.08, 0.0), stud_glow, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Soft additive golden halo around dais floor (NO extra OmniLight!)
	_add_soft_glow_quad(pos + Vector3(0.0, 0.12, 0.0), Vector2(2.45, 2.45), Color(0.98, 0.68, 0.24, 0.16), Vector3(-90.0, 0.0, 0.0))


func _add_iron_vent(pos: Vector3, yaw_deg: float, wood_mat: Material, iron_mat: Material, glow_mat: Material, cast_sh: bool = true) -> void:
	var sh_mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	add_child(holder)
	_add_box_to(holder, Vector3(0.92, 0.72, 0.10), Vector3(0.0, 0.0, 0.02), wood_mat, Vector3.ZERO, sh_mode)
	_add_box_to(holder, Vector3(0.74, 0.56, 0.04), Vector3(0.0, 0.0, 0.05), glow_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for bx in [-0.22, 0.0, 0.22]:
		_add_box_to(holder, Vector3(0.04, 0.58, 0.06), Vector3(bx, 0.0, 0.07), iron_mat, Vector3.ZERO, sh_mode)
	_add_box_to(holder, Vector3(0.76, 0.04, 0.06), Vector3(0.0, 0.0, 0.07), iron_mat, Vector3.ZERO, sh_mode)


func _add_prop_sprite(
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


func _add_floor_decal(fname: String, pos: Vector3, sz: Vector2, alpha: float) -> void:
	var tex := _load_tex(PROP_DIR + fname)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = sz
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	# Natural lit charcoal-dust & ember decal (avoids black-hole look on flagstones!)
	m.albedo_color = Color(0.84, 0.80, 0.76, clampf(alpha * 0.78, 0.48, 0.72))
	m.roughness = 0.98
	m.metallic_specular = 0.0
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _add_charcoal_lumps() -> void:
	# Small scattered 3D matte-black charcoal chunks on hearth apron & flagstones (merged into 1 static batch!)
	var coal_mat := _mat_solid(Color(0.05, 0.045, 0.045, 1.0), 0.98, 0.0)
	var lumps: Array[Dictionary] = [
		{"p": Vector3(-1.35, 0.10, -2.28), "s": Vector3(0.11, 0.06, 0.09), "r": 18.0},
		{"p": Vector3(-0.92, 0.10, -2.14), "s": Vector3(0.09, 0.05, 0.08), "r": -25.0},
		{"p": Vector3(-0.18, 0.10, -2.22), "s": Vector3(0.12, 0.06, 0.10), "r": 36.0},
		{"p": Vector3(0.42, 0.10, -2.36), "s": Vector3(0.09, 0.05, 0.09), "r": -14.0},
		{"p": Vector3(-1.62, 0.03, -1.78), "s": Vector3(0.10, 0.05, 0.08), "r": 12.0},
		{"p": Vector3(-2.68, 0.03, -1.18), "s": Vector3(0.11, 0.06, 0.09), "r": -32.0},
		{"p": Vector3(-3.45, 0.03, -0.95), "s": Vector3(0.08, 0.05, 0.08), "r": 24.0},
		{"p": Vector3(-1.12, 0.03, 0.62), "s": Vector3(0.10, 0.05, 0.09), "r": -18.0},
		{"p": Vector3(-0.48, 0.03, 1.08), "s": Vector3(0.09, 0.05, 0.07), "r": 40.0},
		{"p": Vector3(-0.88, 0.03, 1.24), "s": Vector3(0.08, 0.04, 0.08), "r": 8.0},
		{"p": Vector3(-3.32, 0.03, 2.18), "s": Vector3(0.10, 0.05, 0.08), "r": -22.0},
		{"p": Vector3(-3.78, 0.03, 2.52), "s": Vector3(0.09, 0.05, 0.09), "r": 15.0},
	]
	for l in lumps:
		_add_box(l["s"] as Vector3, l["p"] as Vector3, coal_mat, Vector3(0.0, float(l["r"]), 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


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


func _add_soft_glow_quad(pos: Vector3, sz: Vector2, col: Color, rot_deg: Vector3 = Vector3.ZERO) -> void:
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
	mi.rotation_degrees = rot_deg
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
