extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const PROP_DIR := "res://assets/buildings/props/"
const SIGN_PATH := "res://assets/buildings/props/sign_botany_leaf.png"

# Fits exact cottage_sw lot: 5.4m x 3.6m, front facade at z = 0.0 extending to z = -3.6
const LOT_W := 5.4
const LOT_D := 3.6

var _tex_cache: Dictionary = {}


func _ready() -> void:
	# Explicit label sits cleanly on mossy roof slope above door, ivy & leaf signboard
	set_meta(&"door_label_y", 2.95)
	set_meta(&"door_label_z", -0.45)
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


func _mat_tex(fname: String, surf_w: float, surf_h: float, tint: Color = Color.WHITE, roughness: float = 0.88, emission: Color = Color.BLACK, emission_energy: float = 0.0, one_to_one: bool = false, explicit_uv: Vector2 = Vector2.ZERO) -> StandardMaterial3D:
	var tex := _load_tex(TEX_DIR + fname)
	var uvs: Vector2
	if explicit_uv != Vector2.ZERO:
		uvs = explicit_uv
	elif one_to_one:
		uvs = Vector2.ONE
	else:
		uvs = BuildingStandards.uv_scale_for_surface(surf_w, surf_h, 64.0)
	return BuildingStandards.make_nearest_material(tex, null, tint, uvs, roughness, emission_energy > 0.0, emission, emission_energy)


func _mat_solid(col: Color, roughness: float = 0.86, metallic: float = 0.0, emission_energy: float = 0.0, emission_col: Color = Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	m.metallic = metallic
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission_col
		m.emission_energy_multiplier = emission_energy
	return m


func _mat_clear_glass() -> StandardMaterial3D:
	# Thin clear glass tested cleanly for gl_compatibility: balanced warm amber glow (~28% above 13D-2, Catatan 13D-2)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.84, 0.56, 0.22, 0.19)
	m.roughness = 0.15
	m.metallic = 0.06
	m.emission_enabled = true
	m.emission = Color(0.98, 0.56, 0.16, 1.0)
	m.emission_energy_multiplier = 0.17
	return m


func _build_exterior() -> void:
	var stone_wall := _mat_tex("stone_foundation_dark.png", 3.6, 1.92, Color(0.92, 0.94, 0.98, 1.0))
	var stone_plinth := _mat_tex("stone_foundation_dark.png", 5.4, 0.42, Color(0.84, 0.86, 0.92, 1.0))
	var stone_gable := _mat_tex("stone_foundation_dark.png", 3.4, 1.6)
	# Tahap 13D-1: denser 32 px/m mossy wood shingle roof UVs (smaller, crisper shakes!)
	var roof_mossy := _mat_tex("roof_wood_mossy.png", 3.8, 2.6, Color.WHITE, 0.86, Color.BLACK, 0.0, false, Vector2(5.0, 3.4))
	var wood_dark := _mat_tex("wood_dark_beams.png", 1.4, 1.8)
	var wood_warm := _mat_tex("wood_floor_warm.png", 1.6, 1.4)

	var win_warm := _mat_tex("window_leaded_glass.png", 1.0, 1.0, Color(0.92, 0.78, 0.56, 1.0), 0.25, Color(0.95, 0.58, 0.20, 1.0), 0.45, true)
	var win_dim := _mat_tex("window_leaded_glass.png", 1.0, 1.0, Color(0.62, 0.52, 0.40, 1.0), 0.35, Color(0.85, 0.48, 0.16, 1.0), 0.18, true)

	var glass_clear := _mat_clear_glass()
	var iron_mat := _mat_solid(Color(0.13, 0.14, 0.18, 1.0), 0.45, 0.68)
	var brass_mat := _mat_solid(Color(0.76, 0.60, 0.28, 1.0), 0.38, 0.55)
	var lantern_glow := _mat_solid(Color(0.95, 0.62, 0.22, 1.0), 0.25, 0.0, 0.90, Color(1.0, 0.58, 0.18, 1.0))
	var glasshouse_bg := _mat_solid(Color(0.30, 0.20, 0.11, 1.0), 0.88, 0.0, 0.34, Color(0.96, 0.54, 0.16, 1.0))

	# ---------------------------------------------------------
	# 1. LEFT MAIN LOW STONE COTTAGE (x = -2.70 .. +0.75, width 3.45m, depth 3.40m)
	#    NO wooden-beam/cream-plaster gable like Guild Hall!
	# ---------------------------------------------------------
	var cot_w: float = 3.45
	var cot_cx: float = -0.975
	var cot_d: float = 3.35
	var cot_cz: float = -cot_d * 0.5
	var wall_h: float = 1.90

	_add_box(Vector3(cot_w, wall_h, cot_d), Vector3(cot_cx, wall_h * 0.5, cot_cz), stone_wall)
	_add_box(Vector3(cot_w + 0.18, 0.34, cot_d + 0.14), Vector3(cot_cx, 0.17, cot_cz), stone_plinth)

	# Stone side triangle gables (left & right ends under east-west ridge roof)
	var half_d: float = cot_d * 0.5
	var ridge_h: float = 1.42
	_add_side_triangle(Vector3(cot_cx - cot_w * 0.5 + 0.02, wall_h, cot_cz), half_d, ridge_h, true, stone_gable)
	_add_side_triangle(Vector3(cot_cx + cot_w * 0.5 - 0.02, wall_h, cot_cz), half_d, ridge_h, false, stone_gable)

	# Mossy wood shingle roof slopes facing front (+Z) & back (-Z), peak at y = 3.32m
	var slope_len: float = sqrt(half_d * half_d + ridge_h * ridge_h) + 0.24
	var pitch_deg: float = rad_to_deg(atan2(ridge_h, half_d))
	_add_box(
		Vector3(cot_w + 0.34, 0.15, slope_len),
		Vector3(cot_cx, wall_h + ridge_h * 0.5, cot_cz + half_d * 0.5),
		roof_mossy,
		Vector3(pitch_deg, 0.0, 0.0)
	)
	_add_box(
		Vector3(cot_w + 0.34, 0.15, slope_len),
		Vector3(cot_cx, wall_h + ridge_h * 0.5, cot_cz - half_d * 0.5),
		roof_mossy,
		Vector3(-pitch_deg, 0.0, 0.0)
	)
	# Dark oak ridge beam & overhanging eaves fascia
	_add_box(Vector3(cot_w + 0.42, 0.18, 0.20), Vector3(cot_cx, wall_h + ridge_h + 0.03, cot_cz), wood_dark)
	_add_box(Vector3(cot_w + 0.22, 0.14, 0.14), Vector3(cot_cx, wall_h - 0.02, 0.06), wood_dark)

	# Compact stone chimney on back-left roof (top y = 3.82m — fully visible in game camera!)
	_add_box(Vector3(0.50, 0.88, 0.50), Vector3(-2.05, 3.32, -2.55), stone_plinth)
	_add_box(Vector3(0.62, 0.14, 0.62), Vector3(-2.05, 3.79, -2.55), stone_plinth)

	# Arched Dark Oak Entrance Door aligned exactly to DoorAnchor (x = -1.05, z = 0.02)
	var door_x: float = -1.05
	_add_box(Vector3(1.24, 0.07, 0.24), Vector3(door_x, 0.035, 0.10), stone_plinth)
	_add_box(Vector3(0.18, 1.54, 0.18), Vector3(door_x - 0.52, 0.77, 0.05), stone_plinth)
	_add_box(Vector3(0.18, 1.54, 0.18), Vector3(door_x + 0.52, 0.77, 0.05), stone_plinth)
	_add_box(Vector3(1.20, 0.22, 0.20), Vector3(door_x, 1.62, 0.06), stone_plinth)
	_add_box(Vector3(0.88, 0.14, 0.20), Vector3(door_x, 1.76, 0.06), stone_plinth)
	_add_box(Vector3(0.86, 1.52, 0.08), Vector3(door_x, 0.80, 0.02), wood_dark)
	_add_box(Vector3(0.58, 0.06, 0.03), Vector3(door_x - 0.06, 0.44, 0.07), iron_mat)
	_add_box(Vector3(0.58, 0.06, 0.03), Vector3(door_x - 0.06, 1.24, 0.07), iron_mat)
	_add_box(Vector3(0.09, 0.09, 0.04), Vector3(door_x + 0.24, 0.78, 0.07), brass_mat)

	# Wall lantern to the left of door + Hanging Botanical Leaf Shop Sign to the right of door
	_build_wall_lantern(Vector3(-1.66, 1.38, 0.14), iron_mat, lantern_glow)
	_build_leaf_sign(Vector3(-0.34, 1.44, 0.16), iron_mat)

	# Two recessed leaded cottage windows flanking the door bay
	_build_recessed_window(Vector3(-2.18, 0.96, 0.01), Vector2(0.46, 0.56), wood_dark, iron_mat, win_warm)
	_build_recessed_window(Vector3(0.24, 0.96, 0.01), Vector2(0.52, 0.56), wood_dark, iron_mat, win_dim)

	# Climbing Night Ivy & Muted Purple Moonflowers on Stone Facade + Sidewalk Clay Herb Pots (Pixel Sprites)
	_build_facade_ivy_and_pots()

	# ---------------------------------------------------------
	# 2. RIGHT ATTACHED LEAN-TO GLASSHOUSE (x = +0.75 .. +2.70, width 1.95m, depth 3.0m)
	#    Full mullioned glass walls & sloped mullioned glass roof (thin & transparent!)
	# ---------------------------------------------------------
	_build_attached_glasshouse(stone_plinth, wood_dark, wood_warm, iron_mat, glass_clear, glasshouse_bg)

	# Tahap 15A Anti-Slop: asymmetric mossy corner creep, chipped doorstep edge & tilted garden stake
	var moss_mat := _mat_solid(Color(0.16, 0.24, 0.14, 1.0), 0.96)
	var soil_chip := _mat_solid(Color(0.22, 0.16, 0.12, 1.0), 0.96)
	_add_box(Vector3(0.46, 0.22, 0.12), Vector3(-2.48, 0.24, 0.05), moss_mat, Vector3(0.0, 0.0, 6.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.28, 0.34, 0.10), Vector3(-2.62, 0.52, 0.04), moss_mat, Vector3(0.0, 0.0, -8.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.22, 0.06, 0.14), Vector3(-0.56, 0.04, 0.16), soil_chip, Vector3(0.0, 14.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.045, 0.56, 0.045), Vector3(2.60, 0.28, 0.06), wood_dark, Vector3(4.0, 0.0, -9.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# ---------------------------------------------------------
	# 3. FULL LOT PHYSICS COLLIDER (5.4m x 3.6m)
	# ---------------------------------------------------------
	var body := StaticBody3D.new()
	body.name = "PondokBotaniCollider"
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(LOT_W, 3.8, LOT_D)
	cs.shape = shape
	cs.position = Vector3(0.0, 1.9, -LOT_D * 0.5)
	body.add_child(cs)
	add_child(body)


func _build_attached_glasshouse(stone_mat: Material, wood_dark: Material, wood_warm: Material, iron_mat: Material, glass_clear: Material, glasshouse_bg: Material) -> void:
	var gx0: float = 0.75
	var gx1: float = 2.68
	var gw: float = gx1 - gx0
	var gcx: float = (gx0 + gx1) * 0.5
	var gz_front: float = -0.14
	var gz_back: float = -3.14
	var gd: float = gz_front - gz_back
	var gcz: float = (gz_front + gz_back) * 0.5
	var curb_h: float = 0.40
	var eave_h: float = 1.66
	var back_h: float = 2.52

	# Low stone curb perimeter + interior flagstone floor + warm rear lit showcase backdrop + hanging interior amber glow (0 extra OmniLights!)
	_add_box(Vector3(gw, curb_h, gd), Vector3(gcx, curb_h * 0.5, gcz), stone_mat)
	_add_box(Vector3(gw - 0.14, 1.96, 0.08), Vector3(gcx, 1.42, gz_back + 0.08), glasshouse_bg, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var inner_glow_mat := StandardMaterial3D.new()
	inner_glow_mat.albedo_color = Color(1.0, 0.58, 0.18, 0.14)
	inner_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	inner_glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	inner_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	inner_glow_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	inner_glow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var gq := QuadMesh.new()
	gq.size = Vector2(gw - 0.14, eave_h - curb_h - 0.10)
	var gq_mi := MeshInstance3D.new()
	gq_mi.name = "GlasshouseWarmGlow"
	gq_mi.mesh = gq
	gq_mi.material_override = inner_glow_mat
	gq_mi.position = Vector3(gcx, (curb_h + eave_h) * 0.5, gz_front - 0.10)
	gq_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gq_mi)
	# Warm golden-amber hanging botanical lantern inside glasshouse roof ridge
	var inner_bulb := _mat_solid(Color(0.98, 0.64, 0.22, 1.0), 0.23, 0.0, 0.80, Color(1.0, 0.56, 0.16, 1.0))
	_add_box(Vector3(0.03, 0.34, 0.03), Vector3(gcx, 1.88, gcz + 0.10), iron_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.18, 0.24, 0.18), Vector3(gcx, 1.62, gcz + 0.10), inner_bulb, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Visible tiered wooden herb shelves & pixel-art herb pots / seedling trays INSIDE the glasshouse
	_add_box(Vector3(gw - 0.34, 0.06, 0.34), Vector3(gcx, 0.86, gcz - 0.35), wood_warm, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(gw - 0.34, 0.06, 0.34), Vector3(gcx, 1.38, gcz - 0.55), wood_warm, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(gw - 0.46, 0.06, 0.42), Vector3(gcx, 0.56, gcz + 0.35), wood_warm, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	var pot_xs: Array[float] = [gcx - 0.52, gcx - 0.12, gcx + 0.28, gcx + 0.58]
	var pot_names: Array[String] = ["prop_pot_herb.png", "prop_pot_moonflower.png", "prop_pot_fern.png"]
	for i in range(pot_xs.size()):
		var px: float = pot_xs[i]
		_add_prop_sprite(self, pot_names[i % 3], Vector3(px, 0.89, gcz - 0.35), 0.34, "bottom", false, Color(1.02, 0.92, 0.78, 1.0))
		_add_prop_sprite(self, pot_names[(i + 1) % 3], Vector3(px, 1.41, gcz - 0.55), 0.32, "bottom", false, Color(1.02, 0.92, 0.78, 1.0))
	_add_prop_sprite(self, "prop_seedling_tray.png", Vector3(gcx - 0.30, 0.59, gcz + 0.35), 0.30, "bottom", false, Color(1.02, 0.92, 0.78, 1.0))
	_add_prop_sprite(self, "prop_pot_moonflower.png", Vector3(gcx + 0.35, 0.59, gcz + 0.35), 0.34, "bottom", false, Color(1.02, 0.92, 0.78, 1.0))

	# Dark oak & iron corner posts, eaves sills, and top plates
	var post_spots: Array[Vector2] = [
		Vector2(gx0 + 0.04, gz_front),
		Vector2(gx1 - 0.04, gz_front),
		Vector2(gx1 - 0.04, gz_back),
	]
	for p2 in post_spots:
		var ph: float = eave_h if p2.y > gcz else back_h
		_add_box(Vector3(0.09, ph - curb_h, 0.09), Vector3(p2.x, curb_h + (ph - curb_h) * 0.5, p2.y), wood_dark)

	_add_box(Vector3(gw + 0.06, 0.08, 0.10), Vector3(gcx, curb_h + 0.04, gz_front), wood_dark)
	_add_box(Vector3(gw + 0.06, 0.08, 0.10), Vector3(gcx, eave_h, gz_front), wood_dark)
	_add_box(Vector3(gw + 0.06, 0.08, 0.10), Vector3(gcx, back_h, gz_back), wood_dark)
	_add_box(Vector3(0.10, 0.08, gd + 0.06), Vector3(gx1 - 0.04, curb_h + 0.04, gcz), wood_dark)

	# Front vertical grid mullions & horizontal transom bar
	var f_mull_xs: Array[float] = [gx0 + gw * 0.25, gx0 + gw * 0.50, gx0 + gw * 0.75]
	for mx in f_mull_xs:
		_add_box(Vector3(0.045, eave_h - curb_h, 0.05), Vector3(mx, (curb_h + eave_h) * 0.5, gz_front), iron_mat)
	_add_box(Vector3(gw, 0.045, 0.05), Vector3(gcx, (curb_h + eave_h) * 0.5 + 0.06, gz_front), iron_mat)

	# Thin clear glass panes on Front Wall, East Wall, and Sloped Roof
	_add_box(Vector3(gw - 0.08, eave_h - curb_h - 0.06, 0.02), Vector3(gcx, (curb_h + eave_h) * 0.5, gz_front), glass_clear, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.02, eave_h - curb_h - 0.06, gd - 0.08), Vector3(gx1 - 0.04, (curb_h + eave_h) * 0.5, gcz), glass_clear, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# East side vertical mullions
	var e_mull_zs: Array[float] = [gz_front - gd * 0.33, gz_front - gd * 0.67]
	for mz in e_mull_zs:
		_add_box(Vector3(0.05, eave_h - curb_h, 0.045), Vector3(gx1 - 0.04, (curb_h + eave_h) * 0.5, mz), iron_mat)

	# Sloped Mullioned Glass Roof (sloping forward from y=2.52 at z=-3.14 down to y=1.66 at z=-0.14)
	var roof_rise: float = back_h - eave_h
	var roof_len: float = sqrt(gd * gd + roof_rise * roof_rise) + 0.14
	var roof_pitch: float = rad_to_deg(atan2(roof_rise, gd))
	var roof_mid_y: float = (eave_h + back_h) * 0.5

	_add_box(Vector3(gw - 0.06, 0.025, roof_len), Vector3(gcx, roof_mid_y, gcz), glass_clear, Vector3(roof_pitch, 0.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Dark oak & iron sloped roof rafters + horizontal glass muntin bars
	var rafter_xs: Array[float] = [gx0 + 0.04, gx0 + gw * 0.34, gx0 + gw * 0.67, gx1 - 0.04]
	for rx in rafter_xs:
		_add_box(Vector3(0.06, 0.07, roof_len), Vector3(rx, roof_mid_y + 0.02, gcz), wood_dark, Vector3(roof_pitch, 0.0, 0.0))
	for row_t in [0.33, 0.67]:
		var ry: float = lerpf(back_h, eave_h, row_t)
		var rz: float = lerpf(gz_back, gz_front, row_t)
		_add_box(Vector3(gw, 0.04, 0.04), Vector3(gcx, ry + 0.02, rz), iron_mat)

	# East triangular glass side gable fill under sloped glass roof
	_add_box(Vector3(0.05, 0.06, roof_len), Vector3(gx1 - 0.04, roof_mid_y, gcz), wood_dark, Vector3(roof_pitch, 0.0, 0.0))


func _build_facade_ivy_and_pots() -> void:
	# Climbing pixel-art night ivy clusters with muted purple moonflowers on stone facade
	var ivy_spots: Array[Vector3] = [
		Vector3(-2.46, 1.72, 0.07),
		Vector3(-1.78, 1.84, 0.07),
		Vector3(-0.34, 1.84, 0.07),
		Vector3(0.48, 1.72, 0.07),
	]
	for ip in ivy_spots:
		_add_prop_sprite(self, "prop_ivy_cluster.png", ip, 0.52, "top", false, Color(0.88, 0.88, 0.92, 1.0))

	# Ground herb terracotta pixel-art pots resting neatly against stone wall
	var ground_pots: Array[Vector3] = [
		Vector3(-2.35, 0.0, 0.26),
		Vector3(-1.82, 0.0, 0.26),
		Vector3(-0.46, 0.0, 0.26),
		Vector3(0.18, 0.0, 0.26),
		Vector3(0.58, 0.0, 0.26),
	]
	var pot_names: Array[String] = ["prop_pot_herb.png", "prop_pot_moonflower.png", "prop_pot_fern.png"]
	for i in range(ground_pots.size()):
		_add_prop_sprite(self, pot_names[i % 3], ground_pots[i], 0.42, "bottom", true, Color(0.90, 0.90, 0.92, 1.0))


func _add_prop_sprite(parent: Node3D, fname: String, pos: Vector3, height_m: float, anchor_mode: String = "bottom", billboard_y: bool = false, tint: Color = Color.WHITE) -> Sprite3D:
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
	parent.add_child(sp)
	return sp


func _build_leaf_sign(pos: Vector3, iron_mat: Material) -> void:
	_add_box(Vector3(0.06, 0.06, 0.24), pos + Vector3(0.0, 0.20, -0.06), iron_mat)
	var sign_tex := _load_tex(SIGN_PATH)
	if sign_tex != null:
		var sp := Sprite3D.new()
		sp.name = "BotanyLeafSign"
		sp.texture = sign_tex
		sp.pixel_size = 0.54 / float(maxi(1, sign_tex.get_height()))
		sp.position = pos + Vector3(0.0, 0.02, 0.05)
		sp.shaded = false
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sp)


func _build_recessed_window(pos: Vector3, sz: Vector2, frame_mat: Material, iron_mat: Material, glass_mat: Material) -> void:
	_add_box(Vector3(sz.x, sz.y, 0.02), pos + Vector3(0.0, 0.0, -0.02), glass_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.08, sz.y + 0.12, 0.15), pos + Vector3(-sz.x * 0.5 - 0.04, 0.0, 0.04), frame_mat)
	_add_box(Vector3(0.08, sz.y + 0.12, 0.15), pos + Vector3(sz.x * 0.5 + 0.04, 0.0, 0.04), frame_mat)
	_add_box(Vector3(sz.x + 0.18, 0.09, 0.17), pos + Vector3(0.0, sz.y * 0.5 + 0.04, 0.05), frame_mat)
	_add_box(Vector3(sz.x + 0.22, 0.08, 0.19), pos + Vector3(0.0, -sz.y * 0.5 - 0.04, 0.06), frame_mat)
	_add_box(Vector3(0.03, sz.y, 0.03), pos + Vector3(0.0, 0.0, 0.01), iron_mat)
	_add_box(Vector3(sz.x, 0.03, 0.03), pos + Vector3(0.0, 0.0, 0.01), iron_mat)


func _build_wall_lantern(pos: Vector3, iron_mat: Material, glass_mat: Material) -> void:
	_add_box(Vector3(0.05, 0.05, 0.18), pos + Vector3(0.0, 0.12, -0.06), iron_mat)
	_add_box(Vector3(0.20, 0.05, 0.20), pos + Vector3(0.0, 0.10, 0.02), iron_mat)
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.055
	cyl.bottom_radius = 0.055
	cyl.height = 0.16
	cyl.radial_segments = 10
	var glass_mi := MeshInstance3D.new()
	glass_mi.mesh = cyl
	glass_mi.material_override = glass_mat
	glass_mi.position = pos + Vector3(0.0, 0.0, 0.02)
	glass_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass_mi)
	_add_box(Vector3(0.15, 0.04, 0.15), pos + Vector3(0.0, -0.09, 0.02), iron_mat)


func _add_side_triangle(base_center: Vector3, half_d: float, height: float, face_left: bool, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v_front := Vector3(0.0, 0.0, half_d)
	var v_back := Vector3(0.0, 0.0, -half_d)
	var v_top := Vector3(0.0, height, 0.0)
	if face_left:
		st.set_normal(Vector3(-1.0, 0.0, 0.0))
		st.set_uv(Vector2(0.0, height * 0.5))
		st.add_vertex(v_back)
		st.set_uv(Vector2(half_d * 0.5, 0.0))
		st.add_vertex(v_top)
		st.set_uv(Vector2(half_d, height * 0.5))
		st.add_vertex(v_front)
	else:
		st.set_normal(Vector3(1.0, 0.0, 0.0))
		st.set_uv(Vector2(0.0, height * 0.5))
		st.add_vertex(v_front)
		st.set_uv(Vector2(half_d * 0.5, 0.0))
		st.add_vertex(v_top)
		st.set_uv(Vector2(half_d, height * 0.5))
		st.add_vertex(v_back)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = base_center
	add_child(mi)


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
