extends Node3D

const TEX_DIR := "res://assets/textures/hd2d/"
const PerfOpt := preload("res://scenes/buildings/_shared/building_perf_optimizer.gd")
const StreetMeshes := preload("res://stages/kingdom_street_3d_meshes.gd")

const UPPER_Y := 0.0
const LOWER_Y := -1.2

const STAIR_Z_TOP := -1.0
const STAIR_Z_BOT := 1.0
const BRIDGE_Z_END := 2.90
const CANAL_WATER_Y := -1.32

const BUILDINGS := [
	# Upper Row (fronts at Z = -12.6, sidewalk Z = -12.8..-11.2, doors at Z = -11.8)
	{
		"id": &"tavern", "name": "The Moonlit Tankard", "role": "Tavern & Inn",
		"x": -20.6, "y": UPPER_Y, "z_front": -12.6, "door_z": -11.8, "return_z": -10.5,
		"w": 5.8, "h": 6.4, "d": 4.4, "facade": "facade_timber", "roof": "crimson",
		"awning": "crimson", "balcony": true, "accent": Color(0.98, 0.74, 0.44), "sign": "Tavern",
		"tint": Color(1.0, 0.96, 0.92),
	},
	{
		"id": &"blacksmith", "name": "Blacksmith Forge", "role": "Toko Enhance · Borin",
		"x": -13.4, "y": UPPER_Y, "z_front": -12.6, "door_z": -11.8, "return_z": -10.5,
		"w": 5.8, "h": 6.4, "d": 4.4, "facade": "facade_forge", "roof": "slate",
		"awning": "gold", "balcony": false, "accent": Color(1.0, 0.65, 0.34), "sign": "Forge",
		"tint": Color(1.0, 0.93, 0.88),
	},
	{
		"id": &"noble_manor", "name": "Noble Manor House", "role": "Rumah Bangsawan",
		"x": -6.2, "y": UPPER_Y, "z_front": -12.6, "door_z": -11.8, "return_z": -10.5,
		"w": 6.0, "h": 6.8, "d": 4.5, "facade": "facade_grand", "roof": "slate",
		"awning": "", "balcony": true, "accent": Color(0.98, 0.84, 0.42), "sign": "Manor",
		"tint": Color(0.95, 0.96, 1.0),
	},
	{
		"id": &"guild_hall", "name": "Adventurer's Guild Hall", "role": "Guild & Misi · Aldric",
		"x": 6.2, "y": UPPER_Y, "z_front": -12.6, "door_z": -11.8, "return_z": -10.5,
		"w": 6.2, "h": 7.0, "d": 4.6, "facade": "facade_grand", "roof": "crimson",
		"awning": "", "balcony": true, "accent": Color(0.84, 0.52, 1.0), "sign": "Guild",
		"tint": Color(1.0, 0.96, 0.98),
	},
	{
		"id": &"library", "name": "Royal Library", "role": "Arsip Kerajaan",
		"x": 13.4, "y": UPPER_Y, "z_front": -12.6, "door_z": -11.8, "return_z": -10.5,
		"w": 5.8, "h": 6.5, "d": 4.4, "facade": "facade_timber", "roof": "slate",
		"awning": "", "balcony": true, "accent": Color(0.72, 0.76, 1.0), "sign": "Archive",
		"tint": Color(0.94, 0.96, 1.0),
	},
	{
		"id": &"market_hall", "name": "Night Market Hall", "role": "Pasar Malam",
		"x": 20.6, "y": UPPER_Y, "z_front": -12.6, "door_z": -11.8, "return_z": -10.5,
		"w": 5.8, "h": 6.2, "d": 4.4, "facade": "facade_apothecary", "roof": "crimson",
		"awning": "green", "balcony": false, "accent": Color(0.68, 0.92, 0.56), "sign": "Market",
		"tint": Color(0.98, 1.0, 0.94),
	},

	# Lower Row (fronts at Z = +7.4, sidewalk Z = +7.2..+8.9, doors at Z = +8.2)
	{
		"id": &"cottage_sw", "name": "Pondok Botani Nona", "role": "Warga Kota",
		"x": -20.6, "y": LOWER_Y, "z_front": 7.4, "door_z": 8.2, "return_z": 9.4,
		"w": 5.4, "h": 4.4, "d": 3.6, "facade": "facade_apothecary", "roof": "slate",
		"awning": "", "balcony": false, "accent": Color(0.56, 0.95, 0.74), "sign": "Botany",
		"tint": Color(0.94, 0.99, 0.95),
	},
	{
		"id": &"house_sw", "name": "Rumah Pengrajin Mira", "role": "Artisan",
		"x": -13.4, "y": LOWER_Y, "z_front": 7.4, "door_z": 8.2, "return_z": 9.4,
		"w": 5.4, "h": 4.5, "d": 3.6, "facade": "facade_timber", "roof": "crimson",
		"awning": "", "balcony": false, "accent": Color(0.94, 0.78, 0.86), "sign": "Atelier",
		"tint": Color(1.0, 0.95, 0.93),
	},
	{
		"id": &"armory", "name": "Royal Armory", "role": "Toko Senjata · Seraphina",
		"x": -6.2, "y": LOWER_Y, "z_front": 7.4, "door_z": 8.2, "return_z": 9.4,
		"w": 5.8, "h": 4.6, "d": 3.8, "facade": "facade_forge", "roof": "slate",
		"awning": "crimson", "balcony": true, "accent": Color(0.98, 0.82, 0.38), "sign": "Armory",
		"tint": Color(0.97, 0.94, 0.90),
	},
	{
		"id": &"apothecary", "name": "Alchemist Apothecary", "role": "Toko Ramuan · Vespera",
		"x": 6.2, "y": LOWER_Y, "z_front": 7.4, "door_z": 8.2, "return_z": 9.4,
		"w": 5.8, "h": 4.6, "d": 3.8, "facade": "facade_apothecary", "roof": "slate",
		"awning": "green", "balcony": false, "accent": Color(0.42, 0.94, 0.78), "sign": "Alchemy",
		"tint": Color(0.94, 0.99, 0.97),
	},
	{
		"id": &"house_se", "name": "Rumah Ksatria", "role": "Sir Rowan",
		"x": 13.4, "y": LOWER_Y, "z_front": 7.4, "door_z": 8.2, "return_z": 9.4,
		"w": 5.4, "h": 4.5, "d": 3.6, "facade": "facade_grand", "roof": "slate",
		"awning": "", "balcony": false, "accent": Color(0.76, 0.86, 0.98), "sign": "Knight",
		"tint": Color(0.93, 0.96, 1.0),
	},
	{
		"id": &"cottage_se", "name": "Toko Roti Malam Ottilie", "role": "Bakery",
		"x": 20.6, "y": LOWER_Y, "z_front": 7.4, "door_z": 8.2, "return_z": 9.4,
		"w": 5.4, "h": 4.4, "d": 3.6, "facade": "facade_timber", "roof": "crimson",
		"awning": "gold", "balcony": false, "accent": Color(0.98, 0.82, 0.52), "sign": "Bakery",
		"tint": Color(1.0, 0.96, 0.88),
	},
]

var _mats: Dictionary = {}
var _street_mats: Dictionary = {}
var _street_cells: Dictionary = {}
var _fountain_light: OmniLight3D = null
var _motes: Array[Dictionary] = []
var _mist_wisps: Array[Dictionary] = []
var _flame_nodes: Array[Dictionary] = []
var _custom_exteriors: Dictionary = {}
var _motes_mm: MultiMesh = null
var _mist_mm: MultiMesh = null
var _glow_pools_st: SurfaceTool = null
var _glow_pools_count: int = 0
var _halo_spots: Array[Dictionary] = []
var _time_accum: float = 0.0
var _collider_body: StaticBody3D


func _ready() -> void:
	_init_materials()
	_street_mats = StreetMeshes.build_materials()
	_collider_body = StaticBody3D.new()
	_collider_body.name = "CityColliders"
	_collider_body.collision_layer = 1
	_collider_body.collision_mask = 0
	add_child(_collider_body)

	_build_terraces_and_stairs()
	_build_plaza_ground_details()
	_build_sidewalks()
	_build_ground_decals()
	_build_north_castle_rampart()
	_build_distant_citadel_backdrop()
	_build_outer_terrain_skirt()
	_build_all_townhouses()
	_build_fountain()
	_build_streetlamps_and_braziers()
	_build_plaza_life()
	_commit_street_lot_cells()
	_build_night_trees()
	_build_foreground_eaves()
	_build_dust_motes()
	_build_wind_dust()
	_build_wind_leaves()
	_build_night_mist()
	_build_perimeter_walls()
	_commit_ground_glow_pools()
	_commit_lamp_halos()


func _process(delta: float) -> void:
	_time_accum += delta
	if _motes_mm != null:
		for i in _motes.size():
			var m: Dictionary = _motes[i]
			var base := m["base"] as Vector3
			var ph := float(m["phase"])
			var spd := float(m["speed"])
			var pos := Vector3(
				base.x + sin(_time_accum * spd + ph) * 0.42,
				base.y + fmod(_time_accum * 0.28 + ph, 2.0),
				base.z + cos(_time_accum * spd * 0.8 + ph) * 0.32
			)
			var pulse: float = 0.45 + 0.55 * absf(sin(_time_accum * 1.9 + ph))
			var xform := Transform3D(Basis.from_scale(Vector3.ONE * pulse), pos)
			_motes_mm.set_instance_transform(i, xform)

	if _mist_mm != null:
		for wi in _mist_wisps.size():
			var w: Dictionary = _mist_wisps[wi]
			var wbase := w["base"] as Vector3
			var wph := float(w["phase"])
			var wspd := float(w["speed"])
			var wsc := float(w["scale"])
			var wpos := Vector3(wbase.x + sin(_time_accum * wspd * 0.3 + wph) * 2.0, wbase.y, wbase.z)
			var wxf := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3(wsc, wsc, wsc)), wpos)
			_mist_mm.set_instance_transform(wi, wxf)

	for fl in _flame_nodes:
		var fn := fl["node"] as Node3D
		var ph := float(fl["phase"])
		var s: float = 1.0 + 0.12 * sin(_time_accum * 7.5 + ph) + 0.06 * cos(_time_accum * 12.2 + ph)
		fn.scale = Vector3(s, s * 1.12, s)

	if _fountain_light != null:
		_fountain_light.light_energy = 1.44 + 0.10 * sin(_time_accum * 3.4) + 0.05 * cos(_time_accum * 6.1)


func get_building_entrances() -> Array:
	var result: Array = []
	for b in BUILDINGS:
		var b_id: StringName = b["id"]
		var d_pos := Vector3(float(b["x"]), float(b["y"]) + 0.12, float(b["door_z"]))
		var r_pos := Vector2(float(b["x"]), float(b["return_z"]))
		var label_y: float = -1.0
		var label_z: float = 0.0
		if _custom_exteriors.has(b_id):
			var ext := _custom_exteriors[b_id] as Node3D
			if ext != null:
				label_y = float(ext.get_meta(&"door_label_y", -1.0))
				label_z = float(ext.get_meta(&"door_label_z", 0.0))
				var da := ext.get_node_or_null("DoorAnchor") as Node3D
				if da != null:
					d_pos = Vector3(ext.position.x + da.position.x, ext.position.y + da.position.y, ext.position.z + da.position.z)
				var ra := ext.get_node_or_null("ReturnAnchor") as Node3D
				if ra != null:
					r_pos = Vector2(ext.position.x + ra.position.x, ext.position.z + ra.position.z)
		elif b_id == &"cottage_se":
			label_y = 0.08
			label_z = 0.55
		result.append({
			"id": b_id,
			"name": b["name"],
			"role": b["role"],
			"door_pos": d_pos,
			"return_pos": r_pos,
			"label_y": label_y,
			"label_z": label_z,
			"accent": b["accent"],
		})
	return result


func get_ground_y_for_z(z: float) -> float:
	if z <= STAIR_Z_TOP:
		return UPPER_Y
	if z >= STAIR_Z_BOT:
		return LOWER_Y
	var t: float = (z - STAIR_Z_TOP) / (STAIR_Z_BOT - STAIR_Z_TOP)
	return lerpf(UPPER_Y, LOWER_Y, t)


func _load_prop_tex(filename: String) -> Texture2D:
	var path: String = TEX_DIR + "props/" + filename
	var abs_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return load(path) as Texture2D


func _add_contact_shadow(parent: Node3D, world_pos: Vector3, width: float, depth: float, alpha: float = 0.58) -> void:
	var glow_tex := _load_tex("soft_glow.png")
	var sh_mat := StandardMaterial3D.new()
	sh_mat.albedo_color = Color(0.01, 0.01, 0.03, alpha)
	if glow_tex != null:
		sh_mat.albedo_texture = glow_tex
	sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sh_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var q := QuadMesh.new()
	q.size = Vector2(width, depth)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = sh_mat
	mi.position = Vector3(world_pos.x, world_pos.y + 0.025, world_pos.z)
	mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _add_ground_glow_pool(parent: Node3D, world_pos: Vector3, size: float, col: Color) -> void:
	# Tahap 17C-Fix (DC Budget): Batch ALL 45+ additive ground glow pools into 1 single SurfaceTool mesh (-44 DC!)
	if _glow_pools_st == null:
		_glow_pools_st = SurfaceTool.new()
		_glow_pools_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base: Vector3 = (parent.position if parent != null else Vector3.ZERO) + world_pos
	var cy: float = base.y + 0.035
	var hs: float = size * 0.5
	var p0 := Vector3(base.x - hs, cy, base.z + hs)
	var p1 := Vector3(base.x + hs, cy, base.z + hs)
	var p2 := Vector3(base.x + hs, cy, base.z - hs)
	var p3 := Vector3(base.x - hs, cy, base.z - hs)
	_glow_pools_st.set_color(col); _glow_pools_st.set_normal(Vector3.UP); _glow_pools_st.set_uv(Vector2(0.0, 1.0)); _glow_pools_st.add_vertex(p0)
	_glow_pools_st.set_color(col); _glow_pools_st.set_normal(Vector3.UP); _glow_pools_st.set_uv(Vector2(1.0, 0.0)); _glow_pools_st.add_vertex(p2)
	_glow_pools_st.set_color(col); _glow_pools_st.set_normal(Vector3.UP); _glow_pools_st.set_uv(Vector2(1.0, 1.0)); _glow_pools_st.add_vertex(p1)
	_glow_pools_st.set_color(col); _glow_pools_st.set_normal(Vector3.UP); _glow_pools_st.set_uv(Vector2(0.0, 1.0)); _glow_pools_st.add_vertex(p0)
	_glow_pools_st.set_color(col); _glow_pools_st.set_normal(Vector3.UP); _glow_pools_st.set_uv(Vector2(0.0, 0.0)); _glow_pools_st.add_vertex(p3)
	_glow_pools_st.set_color(col); _glow_pools_st.set_normal(Vector3.UP); _glow_pools_st.set_uv(Vector2(1.0, 0.0)); _glow_pools_st.add_vertex(p2)
	_glow_pools_count += 1


func _commit_ground_glow_pools() -> void:
	if _glow_pools_st == null or _glow_pools_count == 0:
		return
	var glow_tex := _load_tex("soft_glow.png")
	if glow_tex == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = glow_tex
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "TownGroundGlowPools"
	mi.mesh = _glow_pools_st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _commit_lamp_halos() -> void:
	if _halo_spots.is_empty():
		return
	var halo_tex := _load_tex("soft_glow.png")
	if halo_tex == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = halo_tex
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = q
	mm.instance_count = _halo_spots.size()
	for i in _halo_spots.size():
		var hs: Dictionary = _halo_spots[i]
		var sc: float = float(hs["scale"])
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(sc, sc, sc)), hs["pos"] as Vector3))
		mm.set_instance_color(i, hs["color"] as Color)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "TownLampHalosMM"
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


func _add_diorama_prop(parent: Node3D, filename: String, world_pos: Vector3, target_height: float, flip_h: bool = false, shadow_w: float = 0.0) -> Sprite3D:
	var tex := _load_prop_tex(filename)
	var sp := Sprite3D.new()
	sp.texture = tex
	var th: int = tex.get_height() if tex != null else 96
	sp.pixel_size = target_height / float(maxi(1, th))
	sp.position = Vector3(world_pos.x, world_pos.y + target_height * 0.5, world_pos.z)
	sp.shaded = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.flip_h = flip_h
	parent.add_child(sp)

	var sw: float = shadow_w if shadow_w > 0.0 else target_height * 0.72
	_add_contact_shadow(parent, world_pos, sw, sw * 0.68, 0.55)
	return sp


func _load_tex(filename: String) -> Texture2D:
	var path: String = TEX_DIR + filename
	var tex := load(path) as Texture2D
	if tex != null and tex.get_width() >= 16:
		return tex
	var abs_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return tex


func _make_pbr_mat(albedo_file: String, normal_file: String = "", emissive_file: String = "", uv_scale: Vector2 = Vector2.ONE, roughness_val: float = 0.78, normal_strength: float = 1.4, emission_energy: float = 1.65) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _load_tex(albedo_file)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = roughness_val
	mat.uv1_scale = Vector3(uv_scale.x, uv_scale.y, 1.0)
	if normal_file != "":
		mat.normal_enabled = true
		mat.normal_texture = _load_tex(normal_file)
		mat.normal_scale = normal_strength
	if emissive_file != "":
		mat.emission_enabled = true
		mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		mat.emission_texture = _load_tex(emissive_file)
		mat.emission = Color(1.0, 0.88, 0.68, 1.0)
		mat.emission_energy_multiplier = emission_energy
	return mat


func _init_materials() -> void:
	# Tahap 17B-Fix (A1): Warm grey-brown nocturnal stone palette (R > G > B) so amber streetlamps bloom warmly!
	var c_up := _make_pbr_mat("town_env/paving_plaza_cobble.png", "cobblestone_normal.png", "", Vector2(5.0, 2.875), 0.80, 0.55)
	c_up.albedo_color = Color(0.84, 0.80, 0.75, 1.0)
	_mats["cobble_upper"] = c_up

	var c_lo := _make_pbr_mat("town_env/paving_plaza_cobble.png", "cobblestone_normal.png", "", Vector2(5.0, 1.8625), 0.80, 0.55)
	c_lo.albedo_color = Color(0.86, 0.82, 0.76, 1.0)
	_mats["cobble_lower"] = c_lo

	var a_up := _make_pbr_mat("town_env/paving_alley_flagstone.png", "", "", Vector2(5.0, 2.875), 0.82)
	a_up.albedo_color = Color(0.83, 0.79, 0.75, 1.0)
	_mats["alley_upper"] = a_up

	var a_lo := _make_pbr_mat("town_env/paving_alley_flagstone.png", "", "", Vector2(5.0, 1.8625), 0.82)
	a_lo.albedo_color = Color(0.84, 0.80, 0.75, 1.0)
	_mats["alley_lower"] = a_lo

	var sw_mat := _make_pbr_mat("town_env/paving_curb_gutter.png", "", "", Vector2.ONE, 0.79)
	sw_mat.albedo_color = Color(0.86, 0.82, 0.77, 1.0)
	_mats["sidewalk"] = sw_mat
	_mats["sidewalk_lot"] = sw_mat
	_mats["sidewalk_mid"] = sw_mat

	var wall_m := _make_pbr_mat("town_env/wall_fortress_ashlar.png", "", "", Vector2.ONE, 0.84)
	wall_m.albedo_color = Color(0.85, 0.81, 0.78, 1.0)
	_mats["castle_stone"] = wall_m

	# Tahap 17C-Fix: Warm nocturnal perimeter wall materials (calibrated per-face so West shaded wall & E/N/S lit walls match town luma ~35..52!)
	var pwall_m := _make_pbr_mat("town_env/wall_fortress_ashlar.png", "", "", Vector2.ONE, 0.84)
	pwall_m.albedo_color = Color(0.88, 0.84, 0.80, 1.0)
	pwall_m.emission_enabled = true
	pwall_m.emission_texture = pwall_m.albedo_texture
	pwall_m.emission = Color(0.46, 0.41, 0.44, 1.0)
	pwall_m.emission_energy_multiplier = 0.24
	_mats["perimeter_wall"] = pwall_m

	var pwall_lit := _make_pbr_mat("town_env/wall_fortress_ashlar.png", "", "", Vector2.ONE, 0.84)
	pwall_lit.albedo_color = Color(0.84, 0.80, 0.77, 1.0)
	pwall_lit.emission_enabled = true
	pwall_lit.emission_texture = pwall_lit.albedo_texture
	pwall_lit.emission = Color(0.40, 0.36, 0.40, 1.0)
	pwall_lit.emission_energy_multiplier = 0.11
	_mats["perimeter_wall_lit"] = pwall_lit

	var gstone_m := _make_pbr_mat("town_env/wall_fortress_ashlar.png", "", "", Vector2.ONE, 0.84)
	gstone_m.albedo_color = Color(0.82, 0.78, 0.74, 1.0)
	gstone_m.emission_enabled = true
	gstone_m.emission_texture = gstone_m.albedo_texture
	gstone_m.emission = Color(0.50, 0.40, 0.32, 1.0)
	gstone_m.emission_energy_multiplier = 0.14
	_mats["gate_stone"] = gstone_m

	var gwood_m := _make_pbr_mat("wood_planks_albedo.png", "", "", Vector2(1.0, 1.4), 0.84)
	gwood_m.albedo_color = Color(0.88, 0.65, 0.44, 1.0)
	gwood_m.emission_enabled = true
	gwood_m.emission_texture = gwood_m.albedo_texture
	gwood_m.emission = Color(0.68, 0.44, 0.22, 1.0)
	gwood_m.emission_energy_multiplier = 0.36
	_mats["gate_wood"] = gwood_m

	var torch_m := StandardMaterial3D.new()
	torch_m.albedo_color = Color(1.0, 0.78, 0.36, 1.0)
	torch_m.emission_enabled = true
	torch_m.emission = Color(1.0, 0.64, 0.22, 1.0)
	torch_m.emission_energy_multiplier = 1.95
	torch_m.roughness = 0.25
	_mats["torch_glow"] = torch_m

	var step_m := _make_pbr_mat("town_env/paving_promenade.png", "", "", Vector2(3.0, 0.25), 0.79)
	step_m.albedo_color = Color(0.85, 0.80, 0.75, 1.0)
	_mats["castle_step"] = step_m

	_mats["roof_slate"] = _make_pbr_mat("roof_slate_albedo.png", "roof_slate_normal.png", "", Vector2(2.4, 1.6), 0.78, 1.2)
	_mats["roof_crimson"] = _make_pbr_mat("roof_crimson_albedo.png", "roof_slate_normal.png", "", Vector2(2.4, 1.6), 0.78, 1.1)
	_mats["wood"] = _make_pbr_mat("wood_planks_albedo.png", "", "", Vector2(1.0, 1.0), 0.84)

	var door_wood := _make_pbr_mat("wood_planks_albedo.png", "", "", Vector2(1.0, 1.4), 0.88)
	door_wood.albedo_color = Color(0.28, 0.18, 0.12, 1.0)
	_mats["door_wood"] = door_wood

	var prom := _make_pbr_mat("town_env/paving_promenade.png", "", "", Vector2.ONE, 0.79)
	prom.albedo_color = Color(0.86, 0.81, 0.75, 1.0)
	_mats["promenade"] = prom

	var decals_mat := StandardMaterial3D.new()
	decals_mat.albedo_texture = _load_tex("town_env/town_ground_decals_atlas.png")
	decals_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	decals_mat.albedo_color = Color(0.82, 0.80, 0.78, 0.78)
	decals_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	decals_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	decals_mat.roughness = 0.50
	decals_mat.metallic = 0.06
	_mats["ground_decals"] = decals_mat

	var outer_skirt := _make_pbr_mat("town_env/terrain_outer_skirt.png", "", "", Vector2.ONE, 0.94)
	outer_skirt.albedo_color = Color(0.78, 0.76, 0.76, 1.0)
	outer_skirt.emission_enabled = true
	outer_skirt.emission_texture = outer_skirt.albedo_texture
	outer_skirt.emission = Color(0.28, 0.28, 0.34, 1.0)
	outer_skirt.emission_energy_multiplier = 0.36
	_mats["outer_skirt"] = outer_skirt

	var citadel_wall := _make_pbr_mat("town_env/wall_fortress_ashlar.png", "", "", Vector2.ONE, 0.90)
	citadel_wall.albedo_color = Color(0.26, 0.26, 0.36, 1.0)
	_mats["citadel_wall"] = citadel_wall

	var citadel_roof := _make_pbr_mat("roof_slate_albedo.png", "", "", Vector2(2.0, 1.5), 0.88)
	citadel_roof.albedo_color = Color(0.20, 0.22, 0.34, 1.0)
	_mats["citadel_roof"] = citadel_roof

	var facade_kinds: Array[String] = ["facade_grand", "facade_timber", "facade_forge", "facade_apothecary"]
	for kind in facade_kinds:
		_mats[kind] = _make_pbr_mat(kind + "_albedo.png", kind + "_normal.png", kind + "_emissive.png", Vector2.ONE, 0.82, 1.05, 0.90)

	var awning_kinds: Array[String] = ["awning_green", "awning_crimson", "awning_gold"]
	for awn in awning_kinds:
		var am := _make_pbr_mat(awn + "_albedo.png", "", "", Vector2.ONE, 0.88)
		am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		am.alpha_scissor_threshold = 0.5
		am.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats[awn] = am

	var trim := _make_pbr_mat("town_env/wall_fortress_ashlar.png", "", "", Vector2.ONE, 0.84)
	trim.albedo_color = Color(0.84, 0.83, 0.88, 1.0)
	_mats["trim_stone"] = trim

	var dark_stone := _make_pbr_mat("town_env/wall_fortress_ashlar.png", "", "", Vector2.ONE, 0.88)
	dark_stone.albedo_color = Color(0.28, 0.27, 0.36, 1.0)
	_mats["dark_stone"] = dark_stone

	var door_glass := StandardMaterial3D.new()
	door_glass.albedo_color = Color(0.42, 0.24, 0.10, 1.0)
	door_glass.emission_enabled = true
	door_glass.emission = Color(0.85, 0.42, 0.12, 1.0)
	door_glass.emission_energy_multiplier = 0.55
	door_glass.roughness = 0.35
	_mats["door_glass"] = door_glass

	var lantern_glow := StandardMaterial3D.new()
	lantern_glow.albedo_color = Color(0.92, 0.48, 0.12, 1.0)
	lantern_glow.emission_enabled = true
	lantern_glow.emission = Color(1.0, 0.46, 0.10, 1.0)
	lantern_glow.emission_energy_multiplier = 0.85
	_mats["lantern_glow"] = lantern_glow

	var ember := StandardMaterial3D.new()
	ember.albedo_color = Color(0.92, 0.34, 0.06, 1.0)
	ember.emission_enabled = true
	ember.emission = Color(1.0, 0.36, 0.06, 1.0)
	ember.emission_energy_multiplier = 1.05
	_mats["ember_glow"] = ember

	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.14, 0.14, 0.18, 1.0)
	iron.metallic = 0.65
	iron.roughness = 0.48
	_mats["iron"] = iron

	var cloth_sh := load("res://assets/shaders/cloth_banner_sway.gdshader") as Shader
	if cloth_sh != null:
		var b_sm := ShaderMaterial.new()
		b_sm.shader = cloth_sh
		b_sm.set_shader_parameter("albedo_tex", _load_tex("town_env/paving_promenade.png"))
		b_sm.set_shader_parameter("albedo_tint", Color(0.62, 0.18, 0.24, 1.0))
		b_sm.set_shader_parameter("emission_col", Color(0.42, 0.14, 0.18, 1.0))
		b_sm.set_shader_parameter("emission_energy", 0.24)
		b_sm.set_shader_parameter("uv_scale", Vector2(0.5, 1.0))
		b_sm.set_shader_parameter("sway_amp", 0.065)
		_mats["banner"] = b_sm
	else:
		var banner := _make_pbr_mat("town_env/paving_promenade.png", "", "", Vector2(0.5, 1.0), 0.92)
		banner.albedo_color = Color(0.58, 0.16, 0.22, 1.0)
		banner.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats["banner"] = banner


# --- Tahap 17B: True World-Scale 32 px/m SurfaceTool Helpers (Zero UV Stretching!) ---
func _st_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, uv0: Vector2, uv1: Vector2, uv2: Vector2, uv3: Vector2, n: Vector3) -> void:
	var tri := func(a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
		if (c - a).cross(b - a).dot(n) >= 0.0:
			st.set_normal(n); st.set_uv(ua); st.add_vertex(a)
			st.set_normal(n); st.set_uv(ub); st.add_vertex(b)
			st.set_normal(n); st.set_uv(uc); st.add_vertex(c)
		else:
			st.set_normal(n); st.set_uv(ua); st.add_vertex(a)
			st.set_normal(n); st.set_uv(uc); st.add_vertex(c)
			st.set_normal(n); st.set_uv(ub); st.add_vertex(b)
	tri.call(p0, p1, p2, uv0, uv1, uv2)
	tri.call(p0, p2, p3, uv0, uv2, uv3)


func _st_tiled_box(st: SurfaceTool, size: Vector3, center: Vector3, tile_m: float = 2.0, top_full_v: bool = false, flip_top_v: bool = false) -> void:
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var faces: Array[Array] = [
		[Vector3(-hx, -hy, hz), Vector3(hx, -hy, hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz), Vector3(0, 0, 1), size.x / tile_m, size.y / tile_m, false],
		[Vector3(hx, -hy, -hz), Vector3(-hx, -hy, -hz), Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz), Vector3(0, 0, -1), size.x / tile_m, size.y / tile_m, false],
		[Vector3(hx, -hy, hz), Vector3(hx, -hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, hz), Vector3(1, 0, 0), size.z / tile_m, size.y / tile_m, false],
		[Vector3(-hx, -hy, -hz), Vector3(-hx, -hy, hz), Vector3(-hx, hy, hz), Vector3(-hx, hy, -hz), Vector3(-1, 0, 0), size.z / tile_m, size.y / tile_m, false],
		[Vector3(-hx, hy, hz), Vector3(hx, hy, hz), Vector3(hx, hy, -hz), Vector3(-hx, hy, -hz), Vector3(0, 1, 0), size.x / tile_m, 1.0 if top_full_v else size.z / tile_m, true],
	]
	for f in faces:
		var p0: Vector3 = center + (f[0] as Vector3)
		var p1: Vector3 = center + (f[1] as Vector3)
		var p2: Vector3 = center + (f[2] as Vector3)
		var p3: Vector3 = center + (f[3] as Vector3)
		var n: Vector3 = f[4] as Vector3
		var u: float = float(f[5])
		var v: float = float(f[6])
		var is_top: bool = bool(f[7])
		if is_top and top_full_v:
			# V=1 at front edge (+Z, street-facing curb & gutter), V=0 at back edge (-Z, building side)
			var va: float = 0.0 if flip_top_v else 1.0
			var vb: float = 1.0 if flip_top_v else 0.0
			_st_quad(st, p0, p1, p2, p3, Vector2(0.0, va), Vector2(u, va), Vector2(u, vb), Vector2(0.0, vb), n)
		else:
			_st_quad(st, p0, p1, p2, p3, Vector2(0.0, v), Vector2(u, v), Vector2(u, 0.0), Vector2(0.0, 0.0), n)


func _commit_st(parent: Node3D, node_name: String, st: SurfaceTool, mat: Material, cast_shadow_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = cast_shadow_mode
	parent.add_child(mi)
	return mi


func _add_box_mesh(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_shadow_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = cast_shadow_mode
	parent.add_child(mi)
	return mi


func _add_cylinder_mesh(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material, cast_shadow_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 14
	var mi := MeshInstance3D.new()
	mi.mesh = cyl
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = cast_shadow_mode
	parent.add_child(mi)
	return mi


func _add_box_collider(size: Vector3, pos: Vector3, rot_rad: Vector3 = Vector3.ZERO) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = pos
	cs.rotation = rot_rad
	_collider_body.add_child(cs)


func _build_terraces_and_stairs() -> void:
	var ground_root := Node3D.new()
	ground_root.name = "Terraces"
	add_child(ground_root)

	# Subdivided 10m x 5.75m upper ground tiles (6x4 grid) with zone paving variety (plaza cobble vs outer/rear alley flagstone)
	var upper_x: Array[float] = [-25.0, -15.0, -5.0, 5.0, 15.0, 25.0]
	var upper_z: Array[float] = [-21.125, -15.375, -9.625, -3.875]
	for cx in upper_x:
		for cz in upper_z:
			var plane := PlaneMesh.new()
			plane.size = Vector2(10.0, 5.75)
			var mi := MeshInstance3D.new()
			mi.mesh = plane
			var is_alley: bool = (absf(cx) >= 24.5 or cz < -18.0)
			mi.material_override = _mats["alley_upper"] if is_alley else _mats["cobble_upper"]
			mi.position = Vector3(cx, UPPER_Y, cz)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ground_root.add_child(mi)
	_add_box_collider(Vector3(60.0, 1.0, 23.0), Vector3(0.0, UPPER_Y - 0.5, -12.5))

	# Subdivided 10m x 4.35m lower ground tiles (6x4 grid, z=2.60..20.00 cleanly reaching South Fortress Wall!)
	var lower_z: Array[float] = [4.775, 9.125, 13.475, 17.825]
	for cx in upper_x:
		for cz in lower_z:
			var plane := PlaneMesh.new()
			plane.size = Vector2(10.0, 4.35)
			var mi := MeshInstance3D.new()
			mi.mesh = plane
			var is_alley_l: bool = (absf(cx) >= 24.5)
			mi.material_override = _mats["alley_lower"] if is_alley_l else _mats["cobble_lower"]
			mi.position = Vector3(cx, LOWER_Y, cz)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ground_root.add_child(mi)
	_add_box_collider(Vector3(60.0, 1.0, 17.6), Vector3(0.0, LOWER_Y - 0.5, 11.4))

	# Tahap 17C-2 + 17C-Fix: City River Canal (4 merged AABB-safe chunks, -4 DC; extended to x=+-29.2 to seal culvert beds 100%!)
	var canal_groups: Array[Array] = [
		[Vector2(-29.2, -26.88), Vector2(-23.12, -13.6)],
		[Vector2(-13.6, -3.38)],
		[Vector2(3.38, 13.6)],
		[Vector2(13.6, 23.12), Vector2(26.88, 29.2)],
	]
	for wi in canal_groups.size():
		var st_c := SurfaceTool.new()
		st_c.begin(Mesh.PRIMITIVE_TRIANGLES)
		for seg_v in canal_groups[wi]:
			var seg: Vector2 = seg_v as Vector2
			var x0: float = seg.x
			var x1: float = seg.y
			var seg_w: float = x1 - x0
			var mid_x: float = (x0 + x1) * 0.5
			# Upper bank retaining drop (z=-1.00..-0.34, y=-1.68..0.00) + low chiseled canal kerb (h=0.24m, y=0.00..+0.24)
			_st_tiled_box(st_c, Vector3(seg_w, 1.68, 0.66), Vector3(mid_x, -0.84, -0.67), 2.0)
			_st_tiled_box(st_c, Vector3(seg_w, 0.24, 0.42), Vector3(mid_x, 0.12, -0.78), 2.0)
			# Submerged dark wet-stone canal bed (z=-0.34..+2.54, y=-1.78..-1.66)
			_st_tiled_box(st_c, Vector3(seg_w, 0.14, 2.92), Vector3(mid_x, -1.73, 1.10), 2.0)
			# Lower bank stone lip (z=+2.48..+2.86, y=-1.68..-1.04 -> 0.16m low curb above LOWER_Y=-1.20)
			_st_tiled_box(st_c, Vector3(seg_w, 0.64, 0.38), Vector3(mid_x, -1.36, 2.67), 2.0)
			# Carved stone Fountain sluice spouts at x=+-4.2 (feeding the canal from the central Moonlit Fountain!)
			for sl_x in [-4.2, 4.2]:
				if sl_x > x0 + 0.3 and sl_x < x1 - 0.3:
					_st_tiled_box(st_c, Vector3(0.72, 0.34, 0.56), Vector3(sl_x, -0.44, -0.20), 2.0)
					_st_tiled_box(st_c, Vector3(0.56, 0.12, 0.68), Vector3(sl_x, -0.60, -0.14), 2.0)
					_st_tiled_box(st_c, Vector3(0.68, 0.05, 1.60), Vector3(sl_x, 0.025, -1.80), 2.0)
		_commit_st(ground_root, "CanalBank_%d" % wi, st_c, _mats["castle_stone"], GeometryInstance3D.SHADOW_CASTING_SETTING_ON)

	# 3 AABB-safe seamless chunks of Pixel-Art Flowing Canal Water (extended to +-29.2 sealing culvert passages 100%!)
	var water_shader := load("res://assets/shaders/town_canal_water.gdshader") as Shader
	var water_spans: Array[Vector2] = [Vector2(-29.2, -9.2), Vector2(-9.2, 9.2), Vector2(9.2, 29.2)]
	for wj in water_spans.size():
		var wsp: Vector2 = water_spans[wj]
		var wlen: float = wsp.y - wsp.x
		var wx_mid: float = (wsp.x + wsp.y) * 0.5
		var wmat := ShaderMaterial.new()
		wmat.shader = water_shader
		wmat.set_shader_parameter("chunk_len", wlen)
		wmat.set_shader_parameter("x_origin", wx_mid)
		wmat.set_shader_parameter("canal_width", 2.84)
		var wp := PlaneMesh.new()
		wp.size = Vector2(wlen, 2.84)
		var wmi := MeshInstance3D.new()
		wmi.name = "CanalWater_%d" % wj
		wmi.mesh = wp
		wmi.material_override = wmat
		wmi.position = Vector3(wx_mid, CANAL_WATER_Y, 1.07)
		wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ground_root.add_child(wmi)

	# 2 Animated Fountain Sluice Waterfall Curtains (1 merged mesh reusing fountain_water_curtain.gdshader, cast_shadow=OFF!)
	var sl_shader := load("res://assets/shaders/fountain_water_curtain.gdshader") as Shader
	if sl_shader != null:
		var sl_mat := ShaderMaterial.new()
		sl_mat.shader = sl_shader
		var st_sl := SurfaceTool.new()
		st_sl.begin(Mesh.PRIMITIVE_TRIANGLES)
		for sl_x in [-4.2, 4.2]:
			# Curved-step falling water sheet from spout (y=-0.56, z=+0.12) into canal (y=-1.33, z=+0.34)
			var p0 := Vector3(sl_x - 0.22, -0.56, 0.08)
			var p1 := Vector3(sl_x + 0.22, -0.56, 0.08)
			var p2 := Vector3(sl_x + 0.26, CANAL_WATER_Y - 0.02, 0.34)
			var p3 := Vector3(sl_x - 0.26, CANAL_WATER_Y - 0.02, 0.34)
			_st_quad(st_sl, p0, p1, p2, p3, Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0), Vector3(0.0, 0.3, 0.95).normalized())
		_commit_st(ground_root, "CanalSluiceStreams", st_sl, sl_mat, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Full-height water-zone barrier colliders between stairs (100% prevents player & NPCs from falling into the river!)
	var col_segments: Array[Vector2] = [
		Vector2(-28.4, -26.86),
		Vector2(-23.14, -3.38),
		Vector2(3.38, 23.14),
		Vector2(26.86, 28.4),
	]
	for cseg in col_segments:
		_add_box_collider(Vector3(cseg.y - cseg.x, 3.0, 3.82), Vector3((cseg.x + cseg.y) * 0.5, -0.2, 0.95))

	_build_staircase(ground_root, 0.0, 6.0)
	_build_staircase(ground_root, -25.0, 3.0)
	_build_staircase(ground_root, 25.0, 3.0)


func _build_plaza_ground_details() -> void:
	var pg := Node3D.new()
	pg.name = "PlazaFloorDetails"
	add_child(pg)

	# Tahap 17B: Split ceremonial promenade into <= 9.2m chunks with true 32 px/m SurfaceTool slabs (-4 DC vs old 8 boxes!)
	var st_n := SurfaceTool.new()
	st_n.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_tiled_box(st_n, Vector3(4.8, 0.036, 9.2), Vector3(0.0, UPPER_Y + 0.018, -14.6), 2.0)
	_st_tiled_box(st_n, Vector3(0.24, 0.07, 9.2), Vector3(-2.48, UPPER_Y + 0.035, -14.6), 2.0)
	_st_tiled_box(st_n, Vector3(0.24, 0.07, 9.2), Vector3(2.48, UPPER_Y + 0.035, -14.6), 2.0)
	_commit_st(pg, "Promenade_UpperN", st_n, _mats["promenade"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	var st_s := SurfaceTool.new()
	st_s.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_tiled_box(st_s, Vector3(4.8, 0.036, 9.0), Vector3(0.0, UPPER_Y + 0.018, -5.5), 2.0)
	_st_tiled_box(st_s, Vector3(0.24, 0.07, 9.0), Vector3(-2.48, UPPER_Y + 0.035, -5.5), 2.0)
	_st_tiled_box(st_s, Vector3(0.24, 0.07, 9.0), Vector3(2.48, UPPER_Y + 0.035, -5.5), 2.0)
	_st_tiled_box(st_s, Vector3(6.2, 0.04, 6.2), Vector3(0.0, UPPER_Y + 0.020, -5.8), 2.0)
	_st_tiled_box(st_s, Vector3(5.6, 0.052, 5.6), Vector3(0.0, UPPER_Y + 0.026, -5.8), 2.0)
	_commit_st(pg, "Promenade_UpperS_Medallion", st_s, _mats["promenade"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Tahap 17C-3: Lower terrace center stone road extending seamlessly from Central Bridge (z=2.90) to South Gate (z=19.40)
	# Flagstone center (5.2m) flanked by 0.56m beveled double-course stone curbs (3 compact 5.5m chunks -> <=5 OmniLights!)
	var lower_road_spans: Array[Vector2] = [
		Vector2(2.90, 8.40),
		Vector2(8.40, 13.90),
		Vector2(13.90, 19.40),
	]
	for li in lower_road_spans.size():
		var rsp: Vector2 = lower_road_spans[li]
		var cz_l: float = (rsp.x + rsp.y) * 0.5
		var len_l: float = rsp.y - rsp.x
		var st_l := SurfaceTool.new()
		st_l.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st_tiled_box(st_l, Vector3(5.20, 0.036, len_l), Vector3(0.0, LOWER_Y + 0.018, cz_l), 2.0)
		for sx_c in [-1.0, 1.0]:
			var cx_b: float = sx_c * 2.88
			# 0.56m beveled double-course stone curb transition (flagstone <-> cobble, zero sharp seam!)
			_st_tiled_box(st_l, Vector3(0.56, 0.044, len_l), Vector3(cx_b, LOWER_Y + 0.022, cz_l), 2.0)
			_st_tiled_box(st_l, Vector3(0.18, 0.064, len_l), Vector3(cx_b - sx_c * 0.16, LOWER_Y + 0.032, cz_l), 2.0)
			_st_tiled_box(st_l, Vector3(0.14, 0.032, len_l), Vector3(cx_b + sx_c * 0.22, LOWER_Y + 0.016, cz_l), 2.0)
		_commit_st(pg, "Promenade_Lower_%d" % li, st_l, _mats["promenade"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Tahap 17B-Fix (A2) + 17C-3: Intentional 0.56m beveled double-course stone district curbs along x=+-20.0 (flush with canal & south wall!)
	for sx_div in [-20.0, 20.0]:
		var tag_d: String = "W" if sx_div < 0.0 else "E"
		var st_du := SurfaceTool.new()
		st_du.begin(Mesh.PRIMITIVE_TRIANGLES)
		# Continuous upper district border from canal upper kerb (-0.98) to upper sidewalk curb (-11.12)
		_st_tiled_box(st_du, Vector3(0.56, 0.034, 10.14), Vector3(sx_div, UPPER_Y + 0.017, -6.05), 2.0)
		_st_tiled_box(st_du, Vector3(0.14, 0.048, 10.14), Vector3(sx_div - 0.24, UPPER_Y + 0.024, -6.05), 2.0)
		_st_tiled_box(st_du, Vector3(0.14, 0.048, 10.14), Vector3(sx_div + 0.24, UPPER_Y + 0.024, -6.05), 2.0)
		_commit_st(pg, "LaneDivider_U_%s" % tag_d, st_du, _mats["promenade"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

		var st_dl := SurfaceTool.new()
		st_dl.begin(Mesh.PRIMITIVE_TRIANGLES)
		# Continuous lower district border from lower sidewalk curb (8.88) to South Fortress Wall inner face (18.8)
		_st_tiled_box(st_dl, Vector3(0.56, 0.034, 9.92), Vector3(sx_div, LOWER_Y + 0.017, 13.84), 2.0)
		_st_tiled_box(st_dl, Vector3(0.14, 0.048, 9.92), Vector3(sx_div - 0.24, LOWER_Y + 0.024, 13.84), 2.0)
		_st_tiled_box(st_dl, Vector3(0.14, 0.048, 9.92), Vector3(sx_div + 0.24, LOWER_Y + 0.024, 13.84), 2.0)
		_commit_st(pg, "LaneDivider_L_%s" % tag_d, st_dl, _mats["promenade"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _build_staircase(parent: Node3D, center_x: float, width: float) -> void:
	# Tahap 17C-2: Stairs descending (-1.0..+1.0) seamlessly into a Stone Arch Canal Bridge (+1.0..+2.90) over the river!
	# Zero intersection & zero z-fighting with CanalBank segments (banks end at +-3.38 / +-23.12 / +-26.88)!
	var stair_grp := Node3D.new()
	stair_grp.name = "StairBridge_%d" % roundi(center_x)
	parent.add_child(stair_grp)
	var steps: int = 7
	var z_span: float = STAIR_Z_BOT - STAIR_Z_TOP
	var dz: float = z_span / float(steps)
	var dy: float = (UPPER_Y - LOWER_Y) / float(steps)

	var st_steps := SurfaceTool.new()
	st_steps.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in steps:
		var step_y_top: float = UPPER_Y - float(i) * dy
		var step_h: float = step_y_top - LOWER_Y
		var sz: float = STAIR_Z_TOP + (float(i) + 0.5) * dz
		if step_h > 0.04:
			_st_tiled_box(st_steps, Vector3(width, step_h + 0.45, dz + 0.02), Vector3(center_x, LOWER_Y - 0.225 + step_h * 0.5, sz), 2.0)
	# Flat stone bridge deck crossing the flowing canal (z = +1.00 .. +2.90, deck top = LOWER_Y = -1.20, clearing water at -1.32!)
	var br_len: float = BRIDGE_Z_END - STAIR_Z_BOT
	var br_mid_z: float = (STAIR_Z_BOT + BRIDGE_Z_END) * 0.5
	_st_tiled_box(st_steps, Vector3(width, 0.14, br_len + 0.04), Vector3(center_x, LOWER_Y - 0.07, br_mid_z), 2.0)
	_commit_st(stair_grp, "StairBridgeDeck_%d" % roundi(center_x), st_steps, _mats["promenade"], GeometryInstance3D.SHADOW_CASTING_SETTING_ON)

	# Stepped stone cheek-walls + arched bridge parapets + canal piers + newels strictly inside [width*0.5+0.02 .. width*0.5+0.36]
	var st_cheeks := SurfaceTool.new()
	st_cheeks.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rail_angle: float = atan2(UPPER_Y - LOWER_Y, z_span)
	var rail_dy: float = UPPER_Y - LOWER_Y
	var rail_len: float = sqrt(z_span * z_span + rail_dy * rail_dy) + 0.16
	for side in [-1.0, 1.0]:
		var rx: float = center_x + side * (width * 0.5 + 0.18)
		# 3 stepped stair cheek-wall tiers (z=-1.0..+1.0)
		for ti in 3:
			var z0_t: float = lerpf(STAIR_Z_TOP, STAIR_Z_BOT, float(ti) / 3.0)
			var z1_t: float = lerpf(STAIR_Z_TOP, STAIR_Z_BOT, float(ti + 1) / 3.0)
			var top_y: float = lerpf(UPPER_Y + 0.42, LOWER_Y + 0.46, (float(ti) + 0.5) / 3.0)
			var h_t: float = top_y - (LOWER_Y - 0.46)
			_st_tiled_box(st_cheeks, Vector3(0.32, h_t, (z1_t - z0_t) + 0.02), Vector3(rx, (LOWER_Y - 0.46) + h_t * 0.5, (z0_t + z1_t) * 0.5), 2.0)
			_st_tiled_box(st_cheeks, Vector3(0.38, 0.08, (z1_t - z0_t) + 0.04), Vector3(rx, top_y + 0.04, (z0_t + z1_t) * 0.5), 2.0)
		# Bridge low stone parapet (z=+1.00..+2.90, h=0.40m above deck) + stone bridge piers dipping cleanly into canal bed
		_st_tiled_box(st_cheeks, Vector3(0.32, 0.52, br_len), Vector3(rx, LOWER_Y + 0.14, br_mid_z), 2.0)
		_st_tiled_box(st_cheeks, Vector3(0.38, 0.08, br_len + 0.04), Vector3(rx, LOWER_Y + 0.42, br_mid_z), 2.0)
		# Submerged masonry bridge abutment piers at north (z=1.02) & south (z=2.76) edges of water span
		_st_tiled_box(st_cheeks, Vector3(0.36, 0.62, 0.36), Vector3(rx, LOWER_Y - 0.34, STAIR_Z_BOT + 0.06), 2.0)
		_st_tiled_box(st_cheeks, Vector3(0.36, 0.62, 0.36), Vector3(rx, LOWER_Y - 0.34, BRIDGE_Z_END - 0.14), 2.0)
		# Top & south-landing chiseled newel posts
		_st_tiled_box(st_cheeks, Vector3(0.36, 1.80, 0.36), Vector3(rx, LOWER_Y + 0.90, STAIR_Z_TOP - 0.04), 2.0)
		_st_tiled_box(st_cheeks, Vector3(0.42, 0.10, 0.42), Vector3(rx, LOWER_Y + 1.84, STAIR_Z_TOP - 0.04), 2.0)
		_st_tiled_box(st_cheeks, Vector3(0.36, 0.62, 0.36), Vector3(rx, LOWER_Y + 0.31, BRIDGE_Z_END + 0.02), 2.0)
		_st_tiled_box(st_cheeks, Vector3(0.42, 0.10, 0.42), Vector3(rx, LOWER_Y + 0.66, BRIDGE_Z_END + 0.02), 2.0)
		# Continuous side parapet collider along full stair + bridge length (prevents stepping off bridge into canal!)
		_add_box_collider(Vector3(0.36, 1.8, (BRIDGE_Z_END - STAIR_Z_TOP) + 0.2), Vector3(rx, 0.0, (STAIR_Z_TOP + BRIDGE_Z_END) * 0.5))
	_commit_st(stair_grp, "StairBridgeCheeks_%d" % roundi(center_x), st_cheeks, _mats["castle_stone"], GeometryInstance3D.SHADOW_CASTING_SETTING_ON)

	# Walkable sloped stair ramp collider + flat bridge deck collider
	var thick: float = 0.30
	var ramp_center := Vector3(
		center_x,
		(UPPER_Y + LOWER_Y) * 0.5 - thick * 0.5 * cos(rail_angle),
		(STAIR_Z_TOP + STAIR_Z_BOT) * 0.5 - thick * 0.5 * sin(rail_angle)
	)
	_add_box_collider(Vector3(width, thick, rail_len), ramp_center, Vector3(rail_angle, 0.0, 0.0))
	_add_box_collider(Vector3(width, 0.30, br_len + 0.16), Vector3(center_x, LOWER_Y - 0.15, br_mid_z))


func _build_sidewalks() -> void:
	var sw_root := Node3D.new()
	sw_root.name = "Sidewalks"
	add_child(sw_root)

	# Tahap 17B: 7 per-lot sidewalk segments using paving_curb_gutter.png (slabs + chiseled curb + street-edge drainage gutter!)
	var segs: Array[Dictionary] = [
		{"x": -22.0, "w": 10.0},
		{"x": -13.5, "w": 7.0},
		{"x": -6.5, "w": 7.0},
		{"x": 0.0, "w": 6.0},
		{"x": 6.5, "w": 7.0},
		{"x": 13.5, "w": 7.0},
		{"x": 22.0, "w": 10.0},
	]
	for si in segs.size():
		var seg: Dictionary = segs[si]
		var sx: float = float(seg["x"])
		var sw: float = float(seg["w"])
		var st_u := SurfaceTool.new()
		st_u.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st_tiled_box(st_u, Vector3(sw, 0.14, 1.75), Vector3(sx, UPPER_Y + 0.05, -11.95), 2.0, true, false)
		_commit_st(sw_root, "Sidewalk_U_%d" % si, st_u, _mats["sidewalk_lot"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

		var st_l := SurfaceTool.new()
		st_l.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st_tiled_box(st_l, Vector3(sw, 0.14, 1.75), Vector3(sx, LOWER_Y + 0.05, 8.05), 2.0, true, false)
		_commit_st(sw_root, "Sidewalk_L_%d" % si, st_l, _mats["sidewalk_lot"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _build_ground_decals() -> void:
	# Tahap 17B: 36 non-repeating Nano Banana ground decals (cracks=0, moss=1, puddle=2, wheel_wear=3)
	# Batched per compact lot cell (AABB <= 10.5m, cast_shadow=OFF, 0 new OmniLights!)
	var d_root := Node3D.new()
	d_root.name = "GroundDecals"
	add_child(d_root)

	# [x, y, z, size_m, yaw_deg, slot (0=crack, 1=moss, 2=puddle, 3=wear)]
	var specs: Array[Array] = [
		# Upper West (Tavern / Blacksmith / Plaza W)
		[-22.8, UPPER_Y, -9.2, 1.85, 14.0, 1],
		[-18.4, UPPER_Y, -9.8, 1.70, -8.0, 0],
		[-14.2, UPPER_Y, -9.4, 2.20, 88.0, 3],
		[-11.8, UPPER_Y, -7.2, 2.15, 72.0, 3],
		[-16.4, UPPER_Y, -3.4, 1.65, 22.0, 2],
		[-20.8, UPPER_Y, -2.0, 1.90, -18.0, 1],
		[-8.6, UPPER_Y, -2.1, 1.75, 11.0, 1],
		[-7.4, UPPER_Y, -8.8, 1.55, 34.0, 0],
		# Upper Center (Fountain / Promenade / Portal approach)
		[-2.4, UPPER_Y, -4.4, 1.55, 18.0, 2],
		[2.3, UPPER_Y, -7.0, 1.60, -24.0, 2],
		[-1.6, UPPER_Y, -13.6, 1.50, 9.0, 0],
		[1.8, UPPER_Y, -15.8, 1.65, -14.0, 1],
		# Upper East (Guild / Library / Market)
		[8.2, UPPER_Y, -9.5, 1.60, -20.0, 0],
		[12.4, UPPER_Y, -8.6, 1.80, 12.0, 2],
		[16.2, UPPER_Y, -9.6, 2.25, 92.0, 3],
		[21.4, UPPER_Y, -9.8, 2.10, 66.0, 3],
		[18.2, UPPER_Y, -2.2, 1.85, -16.0, 1],
		[23.6, UPPER_Y, -3.0, 1.95, 28.0, 1],
		[10.2, UPPER_Y, -2.0, 1.65, 42.0, 0],
		# Lower Row (West -> Center -> East)
		[-23.4, LOWER_Y, 10.4, 1.90, 15.0, 1],
		[-18.8, LOWER_Y, 10.6, 1.70, -12.0, 2],
		[-14.6, LOWER_Y, 10.8, 2.10, 86.0, 3],
		[-10.4, LOWER_Y, 9.6, 1.60, 25.0, 0],
		[-6.8, LOWER_Y, 11.0, 1.75, -18.0, 2],
		[-2.8, LOWER_Y, 5.2, 1.65, 8.0, 1],
		[2.6, LOWER_Y, 5.4, 1.60, -22.0, 0],
		[-1.8, LOWER_Y, 12.8, 1.65, 31.0, 0],
		[1.4, LOWER_Y, 14.5, 1.75, -12.0, 0],
		[-1.3, LOWER_Y, 15.1, 1.85, 4.0, 3],
		[4.6, LOWER_Y, 11.2, 1.75, -10.0, 2],
		[9.2, LOWER_Y, 10.4, 1.60, 18.0, 0],
		[13.4, LOWER_Y, 10.2, 2.15, 94.0, 3],
		[17.6, LOWER_Y, 10.8, 1.80, -26.0, 2],
		[23.2, LOWER_Y, 10.6, 1.95, 14.0, 1],
		# Damp moss along south bank of canal (z=3.18, clear of lower kerb z=2.86!)
		[-18.0, LOWER_Y, 3.18, 1.75, 6.0, 1],
		[-9.0, LOWER_Y, 3.18, 1.65, -14.0, 1],
		[9.2, LOWER_Y, 3.18, 1.75, 12.0, 1],
		[18.2, LOWER_Y, 3.18, 1.75, -8.0, 1],
	]

	var buckets: Dictionary = {}
	for sp in specs:
		var pos := Vector3(float(sp[0]), float(sp[1]) + 0.018, float(sp[2]))
		var sz: float = float(sp[3])
		var yaw: float = deg_to_rad(float(sp[4]))
		var slot: int = int(sp[5])
		var ck: String = StreetMeshes.lot_cell_key(pos)
		if not buckets.has(ck):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			buckets[ck] = st
		var st_b: SurfaceTool = buckets[ck] as SurfaceTool
		var hs: float = sz * 0.5
		var basis := Basis(Vector3.UP, yaw)
		var p0: Vector3 = pos + basis * Vector3(-hs, 0.0, hs)
		var p1: Vector3 = pos + basis * Vector3(hs, 0.0, hs)
		var p2: Vector3 = pos + basis * Vector3(hs, 0.0, -hs)
		var p3: Vector3 = pos + basis * Vector3(-hs, 0.0, -hs)
		var u0: float = float(slot % 2) * 0.5 + 0.012
		var v0: float = float(slot / 2) * 0.5 + 0.012
		var u1: float = u0 + 0.476
		var v1: float = v0 + 0.476
		_st_quad(st_b, p0, p1, p2, p3, Vector2(u0, v1), Vector2(u1, v1), Vector2(u1, v0), Vector2(u0, v0), Vector3.UP)

	var keys: Array = buckets.keys()
	keys.sort()
	for ck_v in keys:
		var ck: String = str(ck_v)
		_commit_st(d_root, "GroundDecalCell_%s" % ck, buckets[ck] as SurfaceTool, _mats["ground_decals"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _build_north_castle_rampart() -> void:
	# Tahap 17C-Fix: Merged West/East fortress rampart halves with warm perimeter_wall material + emissive sconces (-11 DC, <=1 OmniLight!)
	var cr := Node3D.new()
	cr.name = "NorthCastleRampart"
	add_child(cr)

	var st_nw := SurfaceTool.new()
	st_nw.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_ne := SurfaceTool.new()
	st_ne.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_ban := SurfaceTool.new()
	st_ban.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_glo := SurfaceTool.new()
	st_glo.begin(Mesh.PRIMITIVE_TRIANGLES)

	for side_i in range(2):
		var st_m: SurfaceTool = st_nw if side_i == 0 else st_ne
		var x0: float = -28.0 if side_i == 0 else 3.2
		var x1: float = -3.2 if side_i == 0 else 28.0
		var w_len: float = x1 - x0
		var mx: float = (x0 + x1) * 0.5
		_st_tiled_box(st_m, Vector3(w_len, 6.2, 2.4), Vector3(mx, 3.1, -22.2), 2.0)
		_st_tiled_box(st_m, Vector3(w_len, 0.28, 2.75), Vector3(mx, 6.12, -22.12), 2.0)
		_st_tiled_box(st_m, Vector3(w_len, 0.24, 2.62), Vector3(mx, 3.20, -22.15), 2.0)
		var cx: float = x0 + 1.0
		while cx <= x1 - 0.8:
			if absf(cx) > 3.6:
				_st_tiled_box(st_m, Vector3(1.05, 0.88, 0.56), Vector3(cx, 6.65, -21.12), 2.0)
				_st_tiled_box(st_m, Vector3(1.18, 0.14, 0.66), Vector3(cx, 7.12, -21.12), 2.0)
			cx += 2.0
		# Portal gate bridge half + flanking portal tower
		var sx: float = -4.6 if side_i == 0 else 4.6
		var bx: float = -2.125 if side_i == 0 else 2.125
		_st_tiled_box(st_m, Vector3(4.25, 2.6, 2.6), Vector3(bx, 5.4, -22.1), 2.0)
		_st_tiled_box(st_m, Vector3(4.40, 0.30, 2.85), Vector3(bx, 6.72, -22.05), 2.0)
		_st_tiled_box(st_m, Vector3(2.8, 8.2, 2.8), Vector3(sx, 4.1, -21.2), 2.0)
		_st_tiled_box(st_m, Vector3(3.15, 0.36, 3.15), Vector3(sx, 8.32, -21.2), 2.0)
		_st_tiled_box(st_m, Vector3(3.0, 0.24, 3.0), Vector3(sx, 4.2, -21.2), 2.0)
		_st_tiled_box(st_ban, Vector3(0.68, 2.2, 0.06), Vector3(sx, 5.1, -19.74), 2.0)
		_st_tiled_box(st_glo, Vector3(0.28, 0.42, 0.24), Vector3(sx, 2.2, -19.7), 2.0)
		_halo_spots.append({"pos": Vector3(sx, 2.2, -19.55), "scale": 1.65, "color": Color(1.0, 0.72, 0.28, 0.44)})
		_add_box_collider(Vector3(2.8, 6.0, 2.8), Vector3(sx, 3.0, -21.2))
		# Wall torches along North Rampart
		for tx in [-21.5, -13.5] if side_i == 0 else [13.5, 21.5]:
			_st_tiled_box(st_glo, Vector3(0.24, 0.36, 0.20), Vector3(tx, 3.1, -20.92), 2.0)
			_halo_spots.append({"pos": Vector3(tx, 3.1, -20.80), "scale": 1.50, "color": Color(1.0, 0.68, 0.24, 0.38)})

	_commit_st(cr, "NorthRampart_W", st_nw, _mats["perimeter_wall_lit"], GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	_commit_st(cr, "NorthRampart_E", st_ne, _mats["perimeter_wall_lit"], GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	_commit_st(cr, "NorthRampart_Banners", st_ban, _mats["banner"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_commit_st(cr, "NorthRampart_Torches", st_glo, _mats["torch_glow"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _build_distant_citadel_backdrop() -> void:
	# Tahap 17B: Textured dark-slate gothic citadel + jagged 2-layer nocturnal mountain ridges + pixel Harvest Moon!
	var bg := Node3D.new()
	bg.name = "DistantCitadelBackdrop"
	add_child(bg)

	# Dark inner archway corridor & wrought-iron portcullis behind the Dungeon Gate
	var st_cor := SurfaceTool.new()
	st_cor.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_tiled_box(st_cor, Vector3(9.0, 0.25, 6.0), Vector3(0.0, 0.02, -23.5), 2.0)
	_st_tiled_box(st_cor, Vector3(1.2, 6.0, 6.5), Vector3(-4.0, 3.0, -24.2), 2.0)
	_st_tiled_box(st_cor, Vector3(1.2, 6.0, 6.5), Vector3(4.0, 3.0, -24.2), 2.0)
	_commit_st(bg, "Citadel_GateCorridor", st_cor, _mats["dark_stone"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for bar_i in range(-3, 4):
		_add_box_mesh(bg, Vector3(0.10, 2.1, 0.10), Vector3(float(bar_i) * 0.78, 3.55, -22.2), _mats["iron"], Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Towering distant gothic cathedral keep & textured slate spires (NO untextured solid spire cones!)
	var citadel_specs: Array[Dictionary] = [
		{"x": -11.5, "z": -28.0, "w": 6.5, "h": 11.5, "d": 4.2, "spire_h": 4.4},
		{"x": -4.2, "z": -29.5, "w": 5.4, "h": 13.5, "d": 4.6, "spire_h": 5.4},
		{"x": 0.0, "z": -30.5, "w": 8.4, "h": 15.0, "d": 5.2, "spire_h": 6.2},
		{"x": 4.6, "z": -29.0, "w": 5.2, "h": 12.8, "d": 4.4, "spire_h": 4.8},
		{"x": 12.0, "z": -27.8, "w": 6.8, "h": 11.0, "d": 4.2, "spire_h": 4.0},
	]
	var win_glow := StandardMaterial3D.new()
	win_glow.albedo_color = Color(0.95, 0.62, 0.24, 1.0)
	win_glow.emission_enabled = true
	win_glow.emission = Color(1.0, 0.56, 0.18, 1.0)
	win_glow.emission_energy_multiplier = 0.90

	var st_keeps := SurfaceTool.new()
	st_keeps.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cs in citadel_specs:
		var cx: float = float(cs["x"])
		var cz: float = float(cs["z"])
		var cw: float = float(cs["w"])
		var ch: float = float(cs["h"])
		var cd: float = float(cs["d"])
		var sh: float = float(cs["spire_h"])

		_st_tiled_box(st_keeps, Vector3(cw, ch, cd), Vector3(cx, ch * 0.5, cz), 2.5)

		var cone := CylinderMesh.new()
		cone.top_radius = 0.08
		cone.bottom_radius = cw * 0.50
		cone.height = sh
		cone.radial_segments = 6
		var spire_mi := MeshInstance3D.new()
		spire_mi.mesh = cone
		spire_mi.material_override = _mats["citadel_roof"]
		spire_mi.position = Vector3(cx, ch + sh * 0.5, cz)
		spire_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bg.add_child(spire_mi)

		# Warm glowing cathedral lancet windows
		var wxs: Array[float] = [-cw * 0.22, cw * 0.22]
		for wx in wxs:
			_add_box_mesh(bg, Vector3(0.42, 1.65, 0.12), Vector3(cx + wx, ch * 0.66, cz + cd * 0.51), win_glow, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_commit_st(bg, "Citadel_Keeps", st_keeps, _mats["citadel_wall"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# True jagged polygonal 2-layer nocturnal mountain ridge silhouette (replaces tilted solid boxes!)
	var ridge_mat := StandardMaterial3D.new()
	ridge_mat.vertex_color_use_as_albedo = true
	ridge_mat.roughness = 0.96
	ridge_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var st_r := SurfaceTool.new()
	st_r.begin(Mesh.PRIMITIVE_TRIANGLES)
	var layers: Array[Dictionary] = [
		{"z": -34.2, "col_top": Color(0.055, 0.060, 0.115), "col_bot": Color(0.025, 0.028, 0.055),
		 "pts": [[-46.0, 5.2], [-37.0, 10.6], [-29.0, 7.2], [-21.0, 11.8], [-12.5, 6.8], [-4.0, 9.8], [5.5, 8.2], [15.0, 11.4], [24.0, 7.0], [34.0, 10.8], [46.0, 5.5]]},
		{"z": -38.5, "col_top": Color(0.036, 0.040, 0.082), "col_bot": Color(0.018, 0.020, 0.042),
		 "pts": [[-50.0, 7.0], [-40.0, 14.2], [-28.0, 10.4], [-17.0, 15.8], [-6.0, 11.5], [7.0, 15.2], [19.0, 10.8], [30.0, 14.6], [42.0, 9.6], [50.0, 6.5]]},
	]
	for lay in layers:
		var lz: float = float(lay["z"])
		var c_top: Color = lay["col_top"] as Color
		var c_bot: Color = lay["col_bot"] as Color
		var pts: Array = lay["pts"] as Array
		for i in range(pts.size() - 1):
			var a: Array = pts[i] as Array
			var b: Array = pts[i + 1] as Array
			var p0 := Vector3(float(a[0]), -2.0, lz)
			var p1 := Vector3(float(b[0]), -2.0, lz)
			var p2 := Vector3(float(b[0]), float(b[1]), lz)
			var p3 := Vector3(float(a[0]), float(a[1]), lz)
			st_r.set_normal(Vector3(0, 0, 1))
			st_r.set_color(c_bot); st_r.add_vertex(p0)
			st_r.set_color(c_top); st_r.add_vertex(p3)
			st_r.set_color(c_top); st_r.add_vertex(p2)
			st_r.set_color(c_bot); st_r.add_vertex(p0)
			st_r.set_color(c_top); st_r.add_vertex(p2)
			st_r.set_color(c_bot); st_r.add_vertex(p1)
	_commit_st(bg, "Citadel_MountainRidges", st_r, ridge_mat, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	var bg_trees: Array[Vector3] = [
		Vector3(-22.0, 0.0, -25.0),
		Vector3(-15.5, 0.0, -25.4),
		Vector3(-7.8, 0.0, -25.2),
		Vector3(7.8, 0.0, -25.2),
		Vector3(15.5, 0.0, -25.4),
		Vector3(22.0, 0.0, -25.0),
		# Tahap 17C-Fix: Nocturnal forest silhouettes outside West & East fortress walls (frames battlements, 0 OmniLights!)
		Vector3(-31.8, -0.3, -15.5),
		Vector3(-31.5, -0.3, -7.2),
		Vector3(-31.8, -1.4, 4.8),
		Vector3(-31.6, -1.4, 13.5),
		Vector3(31.8, -0.3, -15.5),
		Vector3(31.5, -0.3, -7.2),
		Vector3(31.8, -1.4, 4.8),
		Vector3(31.6, -1.4, 13.5),
	]
	var bg_instances: Array[Dictionary] = []
	var bg_rng := RandomNumberGenerator.new()
	bg_rng.seed = StreetMeshes.TREE_SEED + 77
	for idx_bg in bg_trees.size():
		var tp: Vector3 = bg_trees[idx_bg]
		var sc: float = 1.32 + bg_rng.randf_range(-0.06, 0.10)
		var yaw: float = bg_rng.randf_range(-0.28, 0.28)
		var xf := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(sc, sc, sc)), tp)
		bg_instances.append({"xf": xf, "variant": idx_bg % 2, "seed_off": idx_bg + 50})
	StreetMeshes.spawn_zone_merged_trees(bg, "BGTree3D", bg_instances, _street_mats, false)

	# Crisp 16-bit Pixel-Art Harvest Moon (replaces untextured SphereMesh!)
	var moon_mat := StandardMaterial3D.new()
	moon_mat.albedo_texture = _load_tex("town_env/moon_pixel_harvest.png")
	moon_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	moon_mat.albedo_color = Color(1.0, 0.96, 0.88, 1.0)
	moon_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	moon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	moon_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var moon_q := QuadMesh.new()
	moon_q.size = Vector2(4.8, 4.8)
	var moon_mi := MeshInstance3D.new()
	moon_mi.name = "PixelHarvestMoon"
	moon_mi.mesh = moon_q
	moon_mi.material_override = moon_mat
	moon_mi.position = Vector3(11.5, 13.8, -33.5)
	moon_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bg.add_child(moon_mi)
	PerfOpt.merge_static_meshes(bg, "Town_DistantCitadel")


func _build_outer_terrain_skirt() -> void:
	# Tahap 17C-Fix: Merged 3-strip dark nocturnal grass & cliff skirt (0 OmniLights, saves -6 DC!)
	# Pulled inward to x=+-28.4 (under wall outer face) so ZERO void gaps can ever appear outside canal culverts!
	var sk := Node3D.new()
	sk.name = "OuterTerrainSkirt"
	add_child(sk)

	var append_slope := func(st: SurfaceTool, x0: float, x1: float, z0: float, z1: float, y_in: float, y_out: float, slope_dir: String) -> void:
		var u_len: float = absf(x1 - x0) / 2.0
		var v_len: float = absf(z1 - z0) / 2.0
		var p0 := Vector3(x0, y_in, z1)
		var p1 := Vector3(x1, y_in, z1)
		var p2 := Vector3(x1, y_in, z0)
		var p3 := Vector3(x0, y_in, z0)
		if slope_dir == "west":
			p0.y = y_out; p3.y = y_out
		elif slope_dir == "east":
			p1.y = y_out; p2.y = y_out
		elif slope_dir == "south":
			p0.y = y_out; p1.y = y_out
		var n: Vector3 = (p2 - p0).cross(p1 - p0).normalized()
		if n.y < 0.0:
			n = -n
		_st_quad(st, p0, p1, p2, p3, Vector2(0.0, v_len), Vector2(u_len, v_len), Vector2(u_len, 0.0), Vector2(0.0, 0.0), n)

	var st_w := SurfaceTool.new(); st_w.begin(Mesh.PRIMITIVE_TRIANGLES)
	append_slope.call(st_w, -46.0, -28.4, -30.0, -1.0, UPPER_Y - 0.06, UPPER_Y - 1.5, "west")
	append_slope.call(st_w, -46.0, -28.4, -1.0, 20.2, LOWER_Y - 0.08, LOWER_Y - 1.5, "west")
	_commit_st(sk, "Skirt_West", st_w, _mats["outer_skirt"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	var st_e := SurfaceTool.new(); st_e.begin(Mesh.PRIMITIVE_TRIANGLES)
	append_slope.call(st_e, 28.4, 46.0, -30.0, -1.0, UPPER_Y - 0.06, UPPER_Y - 1.5, "east")
	append_slope.call(st_e, 28.4, 46.0, -1.0, 20.2, LOWER_Y - 0.08, LOWER_Y - 1.5, "east")
	_commit_st(sk, "Skirt_East", st_e, _mats["outer_skirt"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	var st_s := SurfaceTool.new(); st_s.begin(Mesh.PRIMITIVE_TRIANGLES)
	append_slope.call(st_s, -46.0, 46.0, 19.6, 36.0, LOWER_Y - 0.06, LOWER_Y - 1.6, "south")
	_commit_st(sk, "Skirt_South", st_s, _mats["outer_skirt"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _build_all_townhouses() -> void:
	var root := Node3D.new()
	root.name = "Townhouses"
	add_child(root)
	for b in BUILDINGS:
		_build_townhouse(root, b)


func _build_townhouse(parent: Node3D, cfg: Dictionary) -> void:
	var cx: float = float(cfg["x"])
	var base_y: float = float(cfg["y"])
	var z_front: float = float(cfg["z_front"])
	var w: float = float(cfg["w"])
	var h: float = float(cfg["h"])
	var d: float = float(cfg["d"])
	var z_center: float = z_front - d * 0.5
	var accent: Color = cfg.get("accent", Color(0.95, 0.8, 0.42))

	var b_node := Node3D.new()
	b_node.name = "Bldg_" + str(cfg["id"])
	parent.add_child(b_node)

	var custom_scene_path: String = "res://scenes/buildings/%s/exterior.tscn" % str(cfg["id"])
	if ResourceLoader.exists(custom_scene_path):
		var ext_packed := load(custom_scene_path) as PackedScene
		if ext_packed != null:
			var ext_inst := ext_packed.instantiate() as Node3D
			ext_inst.position = Vector3(cx, base_y, z_front)
			b_node.add_child(ext_inst)
			PerfOpt.disable_micro_mesh_shadows(ext_inst)
			PerfOpt.merge_static_meshes(ext_inst, "MergedExt_" + str(cfg["id"]))
			# Inset box occluder inside solid building shell so props behind buildings can be occluded.
			var occ := OccluderInstance3D.new()
			occ.name = "BuildingOccluder"
			var box_occ := BoxOccluder3D.new()
			box_occ.size = Vector3(maxf(1.0, w - 0.8), maxf(1.5, h - 0.6), maxf(1.0, d - 0.8))
			occ.occluder = box_occ
			occ.position = Vector3(cx, base_y + box_occ.size.y * 0.5, z_center - 0.1)
			b_node.add_child(occ)
			_custom_exteriors[cfg["id"]] = ext_inst
			var glow_pos := Vector3(cx, base_y + 0.12, float(cfg["door_z"]))
			var da := ext_inst.get_node_or_null("DoorAnchor") as Node3D
			if da != null:
				glow_pos = Vector3(cx + da.position.x, base_y + 0.12, z_front + da.position.z)
			_add_ground_glow_pool(b_node, glow_pos, 3.4, Color(1.0, 0.66, 0.24, 0.30))
			return

	_add_box_mesh(b_node, Vector3(w, h, d), Vector3(cx, base_y + h * 0.5, z_center), _mats["castle_stone"])
	_add_box_collider(Vector3(w, h, d), Vector3(cx, base_y + h * 0.5, z_center))

	# Distinct subtle facade tint per building so repeated architectural textures look varied
	var base_facade := _mats[str(cfg["facade"])] as StandardMaterial3D
	var f_mat := base_facade.duplicate() as StandardMaterial3D
	f_mat.albedo_color = cfg.get("tint", Color.WHITE) as Color

	var quad := QuadMesh.new()
	quad.size = Vector2(w, h)
	var facade_mi := MeshInstance3D.new()
	facade_mi.mesh = quad
	facade_mi.material_override = f_mat
	facade_mi.position = Vector3(cx, base_y + h * 0.5, z_front + 0.025)
	facade_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b_node.add_child(facade_mi)

	# 3D protruding stone plinth base & corner pilasters (split cleanly around doorway for fixed buildings like cottage_se!)
	_add_box_mesh(b_node, Vector3(0.36, h, 0.34), Vector3(cx - w * 0.5 + 0.14, base_y + h * 0.5, z_front + 0.10), _mats["trim_stone"])
	_add_box_mesh(b_node, Vector3(0.36, h, 0.34), Vector3(cx + w * 0.5 - 0.14, base_y + h * 0.5, z_front + 0.10), _mats["trim_stone"])
	_add_box_mesh(b_node, Vector3(w + 0.38, 0.22, 0.40), Vector3(cx, base_y + h - 0.06, z_front + 0.14), _mats["trim_stone"])

	if cfg["id"] == &"cottage_se":
		# Clear 1.76m doorway gap through plinth & lower band + standardized contrasting honey-oak door + shadowless awning light!
		var gap_half: float = 0.88
		var side_w: float = (w * 0.5 + 0.19) - gap_half
		var side_off: float = gap_half + side_w * 0.5
		for sx in [-1.0, 1.0]:
			_add_box_mesh(b_node, Vector3(side_w, 0.55, 0.34), Vector3(cx + sx * side_off, base_y + 0.275, z_front + 0.08), _mats["trim_stone"])
			_add_box_mesh(b_node, Vector3(side_w, 0.18, 0.34), Vector3(cx + sx * side_off, base_y + h * 0.34, z_front + 0.10), _mats["trim_stone"])

		var door_honey := _make_pbr_mat("wood_planks_albedo.png", "", "", Vector2(1.0, 1.4), 0.84)
		door_honey.albedo_color = Color(0.66, 0.44, 0.28, 1.0)
		BuildingStandards.build_standard_door_assembly(
			b_node,
			Vector3(cx, base_y, z_front + 0.03),
			Vector2(1.12, 1.68),
			door_honey,
			_mats["wood"],
			_mats["trim_stone"],
			_mats["iron"],
			true
		)
		# Latticed warm glowing glass cleanly in front of door leaf
		_add_box_mesh(b_node, Vector3(0.42, 0.44, 0.04), Vector3(cx, base_y + 1.26, z_front + 0.12), _mats["door_glass"], Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box_mesh(b_node, Vector3(0.46, 0.05, 0.05), Vector3(cx, base_y + 1.26, z_front + 0.13), _mats["iron"])
		_add_box_mesh(b_node, Vector3(0.05, 0.48, 0.05), Vector3(cx, base_y + 1.26, z_front + 0.13), _mats["iron"])
		_add_box_mesh(b_node, Vector3(0.48, 0.06, 0.05), Vector3(cx, base_y + 1.48, z_front + 0.13), _mats["wood"])
		_add_box_mesh(b_node, Vector3(0.48, 0.06, 0.05), Vector3(cx, base_y + 1.04, z_front + 0.13), _mats["wood"])
		_add_crafted_wall_lantern(b_node, Vector3(cx + 0.90, base_y + 1.62, z_front + 0.22))
		var bakery_omni := BuildingStandards.configure_shadowless_omni(
			Vector3(cx, base_y + 1.52, z_front + 0.92),
			Color(1.0, 0.78, 0.44, 1.0),
			1.20,
			5.4,
			1.20
		)
		b_node.add_child(bakery_omni)
	else:
		_add_box_mesh(b_node, Vector3(w + 0.38, 0.55, 0.34), Vector3(cx, base_y + 0.275, z_front + 0.08), _mats["trim_stone"])
		_add_box_mesh(b_node, Vector3(w + 0.34, 0.18, 0.34), Vector3(cx, base_y + h * 0.34, z_front + 0.10), _mats["trim_stone"])

		# 3D doorway surround + textured dark oak door + small warm orange door window + sconce lantern
		_add_box_mesh(b_node, Vector3(0.20, 1.95, 0.26), Vector3(cx - 0.72, base_y + 0.975, z_front + 0.12), _mats["wood"])
		_add_box_mesh(b_node, Vector3(0.20, 1.95, 0.26), Vector3(cx + 0.72, base_y + 0.975, z_front + 0.12), _mats["wood"])
		_add_box_mesh(b_node, Vector3(1.66, 0.22, 0.30), Vector3(cx, base_y + 1.98, z_front + 0.14), _mats["wood"])
		_add_box_mesh(b_node, Vector3(1.16, 1.76, 0.06), Vector3(cx, base_y + 0.92, z_front + 0.05), _mats["door_wood"])
		# Recessed latticed door window (replaces plain yellow square)
		_add_box_mesh(b_node, Vector3(0.40, 0.44, 0.04), Vector3(cx, base_y + 1.30, z_front + 0.08), _mats["door_glass"], Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box_mesh(b_node, Vector3(0.44, 0.05, 0.06), Vector3(cx, base_y + 1.30, z_front + 0.09), _mats["iron"])
		_add_box_mesh(b_node, Vector3(0.05, 0.48, 0.06), Vector3(cx, base_y + 1.30, z_front + 0.09), _mats["iron"])
		_add_box_mesh(b_node, Vector3(0.46, 0.06, 0.06), Vector3(cx, base_y + 1.52, z_front + 0.09), _mats["wood"])
		_add_box_mesh(b_node, Vector3(0.46, 0.06, 0.06), Vector3(cx, base_y + 1.08, z_front + 0.09), _mats["wood"])

		# Doorway crafted iron wall lantern & warm sidewalk spill pool
		_add_crafted_wall_lantern(b_node, Vector3(cx + 0.92, base_y + 1.88, z_front + 0.20))
	_add_ground_glow_pool(b_node, Vector3(cx, base_y + 0.12, float(cfg["door_z"])), 3.4, Color(1.0, 0.66, 0.24, 0.30))

	# Overhanging wooden shop signboard bracket
	var sign_mat := StandardMaterial3D.new()
	sign_mat.albedo_color = accent.darkened(0.45)
	sign_mat.roughness = 0.75
	_add_box_mesh(b_node, Vector3(0.10, 0.10, 0.68), Vector3(cx - w * 0.28, base_y + 2.68, z_front + 0.34), _mats["wood"])
	_add_box_mesh(b_node, Vector3(0.06, 0.42, 0.58), Vector3(cx - w * 0.28, base_y + 2.38, z_front + 0.46), sign_mat)

	# Mounted heraldic facade banners for grand buildings (deep muted velvet cloth, zero glare)
	if str(cfg["facade"]) == "facade_grand":
		var b_mat := StandardMaterial3D.new()
		b_mat.albedo_color = accent.darkened(0.68).lerp(Color(0.16, 0.12, 0.20), 0.42)
		b_mat.roughness = 0.96
		b_mat.metallic = 0.0
		b_mat.emission_enabled = false
		b_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var b_xs: Array[float] = [-w * 0.34, w * 0.34]
		for bx in b_xs:
			_add_box_mesh(b_node, Vector3(0.54, 1.85, 0.08), Vector3(cx + bx, base_y + h * 0.68, z_front + 0.12), b_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	var roof_mat: Material = _mats["roof_crimson"] if str(cfg["roof"]) == "crimson" else _mats["roof_slate"]
	var pitch_deg: float = 36.0
	var pitch_rad: float = deg_to_rad(pitch_deg)
	var half_span: float = d * 0.5 + 0.45
	var slope_len: float = half_span / cos(pitch_rad)
	var roof_h: float = half_span * tan(pitch_rad)
	var ridge_y: float = base_y + h + roof_h

	_add_box_mesh(
		b_node,
		Vector3(w + 0.55, 0.18, slope_len),
		Vector3(cx, base_y + h + roof_h * 0.5, z_center + half_span * 0.5),
		roof_mat,
		Vector3(pitch_deg, 0.0, 0.0)
	)
	_add_box_mesh(
		b_node,
		Vector3(w + 0.55, 0.18, slope_len),
		Vector3(cx, base_y + h + roof_h * 0.5, z_center - half_span * 0.5),
		roof_mat,
		Vector3(-pitch_deg, 0.0, 0.0)
	)
	_add_box_mesh(b_node, Vector3(w + 0.65, 0.24, 0.28), Vector3(cx, ridge_y, z_center), _mats["trim_stone"])
	if base_y >= -0.5:
		var chim_h: float = 1.45
		_add_box_mesh(b_node, Vector3(0.62, chim_h, 0.62), Vector3(cx + w * 0.28, ridge_y + chim_h * 0.28, z_center - 0.35), _mats["castle_stone"])

	if bool(cfg.get("balcony", false)):
		var bal_y: float = base_y + h * 0.36
		_add_box_mesh(b_node, Vector3(w * 0.76, 0.16, 0.85), Vector3(cx, bal_y, z_front + 0.44), _mats["trim_stone"])
		_add_box_mesh(b_node, Vector3(w * 0.76, 0.12, 0.12), Vector3(cx, bal_y + 0.58, z_front + 0.80), _mats["trim_stone"])
		for p_i in range(-2, 3):
			_add_box_mesh(b_node, Vector3(0.11, 0.56, 0.11), Vector3(cx + float(p_i) * (w * 0.16), bal_y + 0.32, z_front + 0.80), _mats["trim_stone"])

	var awn_key: String = str(cfg.get("awning", ""))
	if awn_key != "":
		var awn_quad := QuadMesh.new()
		awn_quad.size = Vector2(w * 0.52, 1.15)
		var awn_mi := MeshInstance3D.new()
		awn_mi.mesh = awn_quad
		awn_mi.material_override = _mats["awning_" + awn_key]
		awn_mi.position = Vector3(cx - w * 0.15, base_y + 2.35, z_front + 0.48)
		awn_mi.rotation_degrees = Vector3(-56.0, 0.0, 0.0)
		b_node.add_child(awn_mi)

	var prop_x: float = cx - w * 0.36
	_add_diorama_prop(b_node, "prop_barrels.png", Vector3(prop_x, base_y + 0.12, z_front + 0.58), 1.02)
	if cfg["id"] in [&"market_hall", &"apothecary", &"cottage_se"]:
		_add_diorama_prop(b_node, "prop_stall.png", Vector3(cx + w * 0.35, base_y + 0.12, z_front + 0.62), 1.38)


func _build_fountain() -> void:
	var f := Node3D.new()
	f.name = "MoonlitFountain"
	f.position = Vector3(0.0, UPPER_Y, -5.8)
	add_child(f)

	# Tahap 16C-1/16C-2: 3D Moonlit Fountain stonework merged into Super-Atlas cell N_C2 (+0 DC), wide upper basin r=0.78m locked
	StreetMeshes.append_fountain_stone_to_cell(_street_cells, f.position)
	StreetMeshes.build_fountain_water_nodes(f)
	StreetMeshes.append_contact_shadow_to_cell(_street_cells, f.position, 2.75, 2.45)

	var water_glow := OmniLight3D.new()
	water_glow.position = Vector3(0.0, 1.45, 0.85)
	water_glow.light_color = Color(0.45, 0.76, 1.0, 1.0)
	water_glow.light_energy = 1.48
	water_glow.omni_range = 6.4
	water_glow.omni_attenuation = 1.20
	water_glow.shadow_enabled = false
	f.add_child(water_glow)
	_fountain_light = water_glow

	_add_ground_glow_pool(f, Vector3(0.0, 0.02, 0.1), 5.6, Color(0.38, 0.72, 1.0, 0.22))

	var col_shape := CylinderShape3D.new()
	col_shape.radius = 1.25
	col_shape.height = 1.6
	var cs := CollisionShape3D.new()
	cs.shape = col_shape
	cs.position = Vector3(0.0, UPPER_Y + 0.8, -5.8)
	_collider_body.add_child(cs)


func _commit_street_lot_cells() -> void:
	var cell_root := Node3D.new()
	cell_root.name = "StreetPropLotCells"
	add_child(cell_root)
	StreetMeshes.commit_lot_cells(cell_root, _street_cells, _street_mats)


func _add_cylinder_collider(radius: float, height: float, pos: Vector3) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = pos
	_collider_body.add_child(cs)


func _build_streetlamps_and_braziers() -> void:
	var lamps_root := Node3D.new()
	lamps_root.name = "StreetlampsAndBraziers"
	add_child(lamps_root)

	# Pilot 1 (Tahap 16B): 9 3D wrought-iron streetlamps batched per compact zone (AABB <= 14 m)
	# Relocations: M1 (clear center lower promenade -> flanking pair at +-3.35), M4 (upper curb z=-11.12 clear of NPCs & doors)
	# Light budget: EXACTLY 7 OmniLight3Ds (4 upper + 3 lower; central pair shares 1 centered OmniLight) -> 24 total town lights (+0)
	var placements: Array[Dictionary] = [
		{"pos": Vector3(-17.0, UPPER_Y, -11.12), "light": true, "energy": 1.75, "light_off": Vector3(0.0, 2.55, 0.55)},
		{"pos": Vector3(-10.35, UPPER_Y, -11.12), "light": true, "energy": 1.75, "light_off": Vector3(0.0, 2.55, 0.55)},
		{"pos": Vector3(10.45, UPPER_Y, -11.12), "light": true, "energy": 1.75, "light_off": Vector3(0.0, 2.55, 0.55)},
		{"pos": Vector3(17.0, UPPER_Y, -11.12), "light": true, "energy": 1.75, "light_off": Vector3(0.0, 2.55, 0.55)},
		{"pos": Vector3(-17.0, LOWER_Y, 8.85), "light": true, "energy": 1.65, "light_off": Vector3(0.0, 2.55, 0.45)},
		{"pos": Vector3(-3.35, LOWER_Y, 8.85), "light": false, "energy": 0.0, "light_off": Vector3.ZERO},
		{"pos": Vector3(3.35, LOWER_Y, 8.85), "light": false, "energy": 0.0, "light_off": Vector3.ZERO},
		{"pos": Vector3(17.0, LOWER_Y, 8.85), "light": true, "energy": 1.65, "light_off": Vector3(0.0, 2.55, 0.45)},
	]

	for p in placements:
		var pos: Vector3 = p["pos"] as Vector3
		StreetMeshes.append_streetlamp_to_cell(_street_cells, pos)
		_add_cylinder_collider(0.22, 2.8, pos + Vector3(0.0, 1.4, 0.0))
		StreetMeshes.append_contact_shadow_to_cell(_street_cells, pos, 0.95, 0.85)

		_halo_spots.append({
			"pos": pos + Vector3(0.0, 2.40, 0.06),
			"scale": 1.92,
			"color": Color(1.0, 0.72, 0.28, 0.42),
		})
		_add_ground_glow_pool(lamps_root, pos, 5.8, Color(1.0, 0.68, 0.24, 0.38))
		_add_ground_glow_pool(lamps_root, pos, 3.0, Color(1.0, 0.78, 0.34, 0.30))

		if bool(p["light"]):
			var om := OmniLight3D.new()
			om.position = pos + (p["light_off"] as Vector3)
			om.light_color = Color(1.0, 0.74, 0.38, 1.0)
			om.light_energy = float(p["energy"])
			om.omni_range = 6.8
			om.omni_attenuation = 1.20
			om.shadow_enabled = false
			lamps_root.add_child(om)

	# Shared 7th OmniLight centered between the flanking lower-promenade lamps (M1 clear center, preserves 24 total)
	var center_lower_om := OmniLight3D.new()
	center_lower_om.position = Vector3(0.0, LOWER_Y + 2.55, 9.35)
	center_lower_om.light_color = Color(1.0, 0.74, 0.38, 1.0)
	center_lower_om.light_energy = 1.75
	center_lower_om.omni_range = 7.0
	center_lower_om.omni_attenuation = 1.20
	center_lower_om.shadow_enabled = false
	lamps_root.add_child(center_lower_om)

	# Crafted stone-and-iron standing lanterns
	# M8: upper stair lanterns nudged to z=-2.45 (clear above bottom HUD bar); M3: eastern lantern at (17.1, -3.4) >= 2.79m clear of table & stall!
	var lanterns: Array[Vector3] = [
		Vector3(-3.5, UPPER_Y, -2.45),
		Vector3(3.5, UPPER_Y, -2.45),
		Vector3(-2.95, UPPER_Y, -17.85),
		Vector3(2.95, UPPER_Y, -17.85),
		Vector3(17.1, UPPER_Y, -3.4),
		Vector3(-3.1, LOWER_Y, 11.65),
		Vector3(3.1, LOWER_Y, 11.65),
	]
	for lpos in lanterns:
		_add_standing_lantern(lamps_root, lpos)
	PerfOpt.disable_micro_mesh_shadows(lamps_root)


func _add_crafted_wall_lantern(parent: Node3D, pos: Vector3) -> void:
	# Iron wall bracket + pitched cap + warm amber glass core + bottom finial
	_add_box_mesh(parent, Vector3(0.06, 0.06, 0.22), pos + Vector3(0.0, 0.16, -0.06), _mats["iron"])
	_add_box_mesh(parent, Vector3(0.24, 0.07, 0.24), pos + Vector3(0.0, 0.14, 0.02), _mats["iron"])
	_add_box_mesh(parent, Vector3(0.14, 0.06, 0.14), pos + Vector3(0.0, 0.20, 0.02), _mats["iron"])
	var glass := _add_cylinder_mesh(parent, 0.065, 0.20, pos + Vector3(0.0, 0.02, 0.02), _mats["lantern_glow"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_flame_nodes.append({"node": glass, "phase": pos.x * 0.9 + pos.z})
	_add_box_mesh(parent, Vector3(0.18, 0.05, 0.18), pos + Vector3(0.0, -0.10, 0.02), _mats["iron"])


func _add_standing_lantern(parent: Node3D, pos: Vector3) -> void:
	# Opaque stone plinth + wrought-iron cage merged into Super-Atlas lot cell (0 extra static DC!)
	StreetMeshes.append_standing_lantern_to_cell(_street_cells, pos)
	var glass := _add_box_mesh(parent, Vector3(0.26, 0.34, 0.26), pos + Vector3(0.0, 0.91, 0.0), _mats["lantern_glow"], Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_flame_nodes.append({"node": glass, "phase": pos.x * 1.1 + pos.z})
	_add_ground_glow_pool(parent, pos, 4.8, Color(1.0, 0.64, 0.24, 0.34))
	_add_box_collider(Vector3(0.68, 1.35, 0.68), pos + Vector3(0.0, 0.675, 0.0))


func _build_plaza_life() -> void:
	var life := Node3D.new()
	life.name = "PlazaVillageProps"
	add_child(life)

	# Pilot 2 (Super-Atlas Per-Lot Cell): 4 3D wrought-iron & oak plaza benches
	var bench_specs: Array[Dictionary] = [
		{"pos": Vector3(-3.8, UPPER_Y, -5.8), "yaw": 90.0},
		{"pos": Vector3(3.8, UPPER_Y, -5.8), "yaw": -90.0},
		{"pos": Vector3(-14.8, UPPER_Y, -5.8), "yaw": 0.0},
		{"pos": Vector3(-14.2, LOWER_Y, 12.4), "yaw": 180.0},
	]
	for bs in bench_specs:
		var bpos: Vector3 = bs["pos"] as Vector3
		var byaw: float = deg_to_rad(float(bs["yaw"]))
		StreetMeshes.append_bench_to_cell(_street_cells, bpos, byaw)
		var is_ns: bool = absf(sin(byaw)) > 0.7
		var sh_w: float = 0.95 if is_ns else 2.15
		var sh_d: float = 2.15 if is_ns else 0.95
		StreetMeshes.append_contact_shadow_to_cell(_street_cells, bpos, sh_w, sh_d)
		_add_box_collider(Vector3(1.94, 0.86, 0.72), bpos + Vector3(0.0, 0.43, 0.0), Vector3(0.0, byaw, 0.0))

	# Tahap 16C-1: 4 upgraded 3D medieval oak tables & turned stools (Super-Atlas per-lot cell)
	# Relocated 3 old tables so ALL 11/11 NPC patrol paths (Elena, Daren, Lina) are 100% collision-free!
	var table_spots: Array[Vector3] = [
		Vector3(14.5, UPPER_Y, -4.4),
		Vector3(9.4, LOWER_Y, 12.15),
		Vector3(13.8, LOWER_Y, 12.15),
		Vector3(-9.8, LOWER_Y, 12.4),
	]
	for tpos in table_spots:
		_build_plaza_table_set(life, tpos)

	# Tahap 16C-2: 4 3D Market Stalls (replaces prop_stall billboards, Super-Atlas striped canopy, >= 2.2m clear of doors, M3 & M8!)
	var stall_specs: Array[Dictionary] = [
		{"pos": Vector3(19.6, UPPER_Y, -5.6), "yaw": -16.0},
		{"pos": Vector3(-19.2, UPPER_Y, -5.6), "yaw": 14.0},
		{"pos": Vector3(18.4, LOWER_Y, 12.2), "yaw": 168.0},
		{"pos": Vector3(-19.2, LOWER_Y, 12.2), "yaw": -168.0},
	]
	for si in stall_specs.size():
		var ss: Dictionary = stall_specs[si]
		var spos: Vector3 = ss["pos"] as Vector3
		var syaw: float = deg_to_rad(float(ss["yaw"]))
		StreetMeshes.append_market_stall_to_cell(_street_cells, spos, syaw, si)
		StreetMeshes.append_contact_shadow_to_cell(_street_cells, spos, 1.95, 1.25)
		_add_box_collider(Vector3(1.72, 1.80, 1.08), spos + Vector3(0.0, 0.90, 0.0), Vector3(0.0, syaw, 0.0))

	# Tahap 16C-2: 13 Thematic 3D Barrel & Crate Clusters with colliders (M7, seed=16042026, rule 16A no. 6)
	# theme: 0=Tavern/Blacksmith West, 1=Manor/Guild Center, 2=Library/Market East, 3=Lower Row
	var barrel_specs: Array[Dictionary] = [
		{"pos": Vector3(-24.5, UPPER_Y, -10.5), "theme": 0},
		{"pos": Vector3(-22.2, UPPER_Y, -5.8), "theme": 0},
		{"pos": Vector3(-9.6, UPPER_Y, -5.4), "theme": 0},
		{"pos": Vector3(-6.8, UPPER_Y, -3.4), "theme": 1},
		{"pos": Vector3(7.2, UPPER_Y, -2.8), "theme": 1},
		{"pos": Vector3(23.9, UPPER_Y, -11.6), "theme": 2},
		{"pos": Vector3(22.3, UPPER_Y, -5.8), "theme": 2},
		{"pos": Vector3(11.4, UPPER_Y, -2.6), "theme": 2},
		{"pos": Vector3(-22.8, LOWER_Y, 12.2), "theme": 3},
		{"pos": Vector3(-16.6, LOWER_Y, 12.2), "theme": 3},
		{"pos": Vector3(-6.4, LOWER_Y, 12.2), "theme": 3},
		{"pos": Vector3(6.4, LOWER_Y, 12.2), "theme": 3},
		{"pos": Vector3(22.0, LOWER_Y, 12.0), "theme": 3},
	]
	for bi in barrel_specs.size():
		var bs_c: Dictionary = barrel_specs[bi]
		var bc_pos: Vector3 = bs_c["pos"] as Vector3
		StreetMeshes.append_barrel_crate_cluster_to_cell(_street_cells, bc_pos, bi, int(bs_c["theme"]))
		StreetMeshes.append_contact_shadow_to_cell(_street_cells, bc_pos, 1.32, 1.05)
		_add_box_collider(Vector3(1.16, 0.96, 0.86), bc_pos + Vector3(0.0, 0.48, 0.0))

	# Tahap 16C-2: 2 3D Merchant Handcarts in non-patrol zones near Blacksmith (M8) & Market Hall
	var cart_specs: Array[Dictionary] = [
		{"pos": Vector3(-11.4, UPPER_Y, -3.2), "yaw": 22.0},
		{"pos": Vector3(22.2, UPPER_Y, -8.6), "yaw": -32.0},
	]
	for ci in cart_specs.size():
		var cs_m: Dictionary = cart_specs[ci]
		var cpos: Vector3 = cs_m["pos"] as Vector3
		var cyaw: float = deg_to_rad(float(cs_m["yaw"]))
		StreetMeshes.append_merchant_cart_to_cell(_street_cells, cpos, cyaw, ci)
		StreetMeshes.append_contact_shadow_to_cell(_street_cells, cpos, 1.90, 1.15)
		_add_box_collider(Vector3(1.94, 1.15, 1.06), cpos + Vector3(0.0, 0.575, 0.0), Vector3(0.0, cyaw, 0.0))

	# Tahap 17C-2: Upper thin iron fences removed cleanly (replaced by low stone city-canal kerb along z=-0.78!)


func _build_plaza_table_set(parent: Node3D, pos: Vector3) -> void:
	var table_y: float = pos.y
	StreetMeshes.append_plaza_table_to_cell(_street_cells, pos)
	StreetMeshes.append_contact_shadow_to_cell(_street_cells, pos, 1.85, 1.45)
	var candle := _add_cylinder_mesh(parent, 0.048, 0.13, Vector3(pos.x, table_y + 0.82, pos.z), _mats["lantern_glow"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_flame_nodes.append({"node": candle, "phase": pos.x + pos.z * 0.7})
	_add_ground_glow_pool(parent, pos, 3.0, Color(1.0, 0.72, 0.32, 0.18))
	_add_box_collider(Vector3(1.60, 1.0, 1.32), Vector3(pos.x, table_y + 0.5, pos.z))


func _build_night_trees() -> void:
	var tr := Node3D.new()
	tr.name = "NightOakTrees"
	add_child(tr)

	# Pilot 3 (Tahap 16B-FIX): 12 Organic 3D Night Oaks (11-12 cards/tree, 2 trunk variants, 3 foliage textures in 1 atlas, seed=16042026)
	# Merged per compact zone (A+B combined) so only 12 shadow-casting tree meshes exist (bark + 2 core canopy cards), outer foliage shadow OFF
	# Tahap 17C-1: Removed west-edge lower tree (-26.2, -1.2, 5.2) per Rafi crop 3; remaining 11 trees untouched
	var spots: Array[Vector3] = [
		Vector3(-25.8, UPPER_Y, -13.6),
		Vector3(25.8, UPPER_Y, -13.6),
		Vector3(-25.4, UPPER_Y, -4.0),
		Vector3(25.4, UPPER_Y, -4.0),
		Vector3(-17.0, UPPER_Y, -18.8),
		Vector3(17.0, UPPER_Y, -18.8),
		Vector3(-9.8, UPPER_Y, -18.8),
		Vector3(9.8, UPPER_Y, -18.8),
		Vector3(-26.2, LOWER_Y, 10.6),
		Vector3(25.4, LOWER_Y, 12.8),
		Vector3(25.4, LOWER_Y, 5.8),
	]
	var variant_order: Array[int] = [0, 1, 1, 0, 1, 0, 0, 1, 0, 1, 0]
	var tree_instances: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = StreetMeshes.TREE_SEED
	for i in spots.size():
		var pos: Vector3 = spots[i]
		var sc: float = rng.randf_range(0.94, 1.08)
		# Keep organic yaw within +-28 deg of camera hemisphere so zero cards turn edge-on while preserving natural variety
		var yaw: float = rng.randf_range(-0.46, 0.46)
		var xf := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(sc, sc, sc)), pos)
		tree_instances.append({"xf": xf, "variant": variant_order[i], "seed_off": i})
		_add_contact_shadow(tr, pos, 2.4 * sc, 1.9 * sc, 0.50)
		_add_cylinder_collider(0.42, 2.8, pos + Vector3(0.0, 1.4, 0.0))

	StreetMeshes.spawn_zone_merged_trees(tr, "Tree3D", tree_instances, _street_mats, true)


func _build_foreground_eaves() -> void:
	# Omit intrusive foreground roofs/dormers along lower sidewalk so cottages, glasshouse, and player stay 100% unobstructed
	return


func _build_dust_motes() -> void:
	var motes_root := Node3D.new()
	motes_root.name = "CrispGoldenFireflies"
	add_child(motes_root)

	var spark_mat := StandardMaterial3D.new()
	spark_mat.albedo_color = Color(1.0, 0.90, 0.56, 0.92)
	spark_mat.emission_enabled = true
	spark_mat.emission = Color(1.0, 0.86, 0.48, 1.0)
	spark_mat.emission_energy_multiplier = 1.6
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spark_mat.billboard_keep_scale = true
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var q_ff := QuadMesh.new()
	q_ff.size = Vector2(0.065, 0.065)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q_ff
	mm.instance_count = 52
	_motes_mm = mm

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "FirefliesMultiMesh"
	mmi.multimesh = mm
	mmi.material_override = spark_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-30.0, -2.5, -21.0), Vector3(60.0, 9.0, 41.0))
	motes_root.add_child(mmi)

	var rng := RandomNumberGenerator.new()
	rng.seed = 918273

	# 32 town plaza fireflies + 12 canal-side fireflies + 8 night-oak tree fireflies (reuses 1 MultiMesh -> +0 DC!)
	var tree_anchors: Array[Vector3] = [
		Vector3(-25.4, UPPER_Y, -4.0), Vector3(25.4, UPPER_Y, -4.0),
		Vector3(-25.8, UPPER_Y, -13.6), Vector3(25.8, UPPER_Y, -13.6),
		Vector3(-26.2, LOWER_Y, 10.6), Vector3(25.4, LOWER_Y, 12.8),
		Vector3(25.4, LOWER_Y, 5.8), Vector3(0.0, UPPER_Y, -5.8),
	]
	for i in 52:
		var base: Vector3
		if i < 32:
			var bx: float = rng.randf_range(-24.0, 24.0)
			var bz: float = rng.randf_range(-17.0, 15.5)
			base = Vector3(bx, get_ground_y_for_z(bz) + rng.randf_range(0.55, 2.7), bz)
		elif i < 44:
			# Hovering softly along the flowing river canal banks & fountain sluices (z = -0.8..+2.8)
			var cx: float = rng.randf_range(-24.5, 24.5)
			var cz: float = rng.randf_range(-0.6, 2.7)
			base = Vector3(cx, CANAL_WATER_Y + rng.randf_range(0.35, 1.45), cz)
		else:
			var anc: Vector3 = tree_anchors[i - 44]
			base = anc + Vector3(rng.randf_range(-1.8, 1.8), rng.randf_range(0.8, 2.6), rng.randf_range(-1.8, 1.8))
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, base))
		_motes.append({
			"base": base,
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.5, 1.25),
		})


func _build_wind_dust() -> void:
	# Tahap 17D-1: 92 subtle West->East wind dust & pollen motes in 1 MultiMeshInstance3D (vertex shader, shadow OFF, 0 OmniLights!)
	var sh := load("res://assets/shaders/wind_dust_mm.gdshader") as Shader
	if sh == null:
		return
	var mat := ShaderMaterial.new()
	mat.shader = sh

	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = 92

	var rng := RandomNumberGenerator.new()
	rng.seed = 170420261
	for i in 92:
		var bx: float = rng.randf_range(-26.5, 26.5)
		var bz: float = rng.randf_range(-19.0, 17.5)
		var by: float = get_ground_y_for_z(bz) + rng.randf_range(0.45, 3.6)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(bx, by, bz)))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "WindDustMultiMesh"
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Explicit world custom AABB so vertex-drifted particles are never falsely frustum-culled!
	mmi.custom_aabb = AABB(Vector3(-32.0, -3.0, -23.0), Vector3(64.0, 10.0, 44.0))
	add_child(mmi)


func _build_wind_leaves() -> void:
	# Tahap 17D-2: 46 pixel-art nocturnal teal & muted-gold leaves drifting West->East (1 MultiMesh, vertex shader, shadow OFF, 0 OmniLights!)
	var sh := load("res://assets/shaders/wind_leaves_mm.gdshader") as Shader
	if sh == null:
		return
	var mat := ShaderMaterial.new()
	mat.shader = sh

	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = 46

	var rng := RandomNumberGenerator.new()
	rng.seed = 170420262
	for i in 46:
		var bx: float = rng.randf_range(-26.0, 26.0)
		var bz: float = rng.randf_range(-18.5, 16.5)
		var by: float = rng.randf_range(-0.6, 5.0)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(bx, by, bz)))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "WindLeavesMultiMesh"
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-32.0, -3.0, -23.0), Vector3(64.0, 11.0, 44.0))
	add_child(mmi)


func _build_night_mist() -> void:
	# Tahap 17A Decision #2 + 17C-2: Batched GroundMistRibbons (12 Sprite3D -> 1 MultiMeshInstance3D, saves -11 DC!)
	var mist_root := Node3D.new()
	mist_root.name = "GroundMistRibbons"
	add_child(mist_root)
	var glow_tex := _load_tex("soft_glow.png")
	if glow_tex == null:
		return
	var mist_mat := StandardMaterial3D.new()
	mist_mat.albedo_texture = glow_tex
	mist_mat.albedo_color = Color(0.46, 0.54, 0.72, 0.032)
	mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mist_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = 12
	_mist_mm = mm

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "GroundMistMultiMesh"
	mmi.multimesh = mm
	mmi.material_override = mist_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mist_root.add_child(mmi)

	var rng := RandomNumberGenerator.new()
	rng.seed = 30491
	for i in 12:
		var bx: float = rng.randf_range(-22.0, 22.0)
		var bz: float = rng.randf_range(-18.0, 12.0)
		var by: float = get_ground_y_for_z(bz) + 0.14
		var sc: float = rng.randf_range(4.5, 7.0)
		var base := Vector3(bx, by, bz)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3(sc, sc, sc)), base))
		_mist_wisps.append({
			"base": base,
			"scale": sc,
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.35, 0.75),
		})


func _build_perimeter_walls() -> void:
	# Tahap 17C-Fix: Merged per-side Fortress Walls (0 OmniLights on W/E/S -> -16 DC!), warm nocturnal perimeter_wall rim,
	# cast_shadow=OFF on West & South walls (eliminates pitch-black shadow walls!), emissive wall torches + halos (0 OmniLights!),
	# and bright warm-lit South Gatehouse!
	var pw := Node3D.new()
	pw.name = "PerimeterFortressWalls"
	add_child(pw)

	# 1. WEST & EAST FORTRESS WALLS (merged 1 stone mesh per side + local iron/torches -> 0 OmniLights!)
	for sx in [-1.0, 1.0]:
		var wx: float = sx * 28.2
		var tag: String = "W" if sx < 0.0 else "E"
		var in_x: float = sx * 27.4 # inner face toward town
		var st_side := SurfaceTool.new()
		st_side.begin(Mesh.PRIMITIVE_TRIANGLES)
		var st_cul_iron := SurfaceTool.new()
		st_cul_iron.begin(Mesh.PRIMITIVE_TRIANGLES)
		var st_tw_glow := SurfaceTool.new()
		st_tw_glow.begin(Mesh.PRIMITIVE_TRIANGLES)

		# Upper wall (z = -21.2..-1.0, h=4.2m above UPPER_Y, merlons to 4.95m)
		_st_tiled_box(st_side, Vector3(1.6, 4.2, 20.2), Vector3(wx, UPPER_Y + 2.1, -11.1), 2.0)
		_st_tiled_box(st_side, Vector3(1.9, 0.24, 20.2), Vector3(wx, UPPER_Y + 4.15, -11.1), 2.0)
		_st_tiled_box(st_side, Vector3(1.78, 0.20, 20.2), Vector3(wx, UPPER_Y + 2.15, -11.1), 2.0)
		var cz: float = -20.2
		while cz <= -1.8:
			_st_tiled_box(st_side, Vector3(0.54, 0.72, 1.05), Vector3(in_x + sx * 0.28, UPPER_Y + 4.60, cz), 2.0)
			cz += 2.0

		# Canal Culvert Arch Bridge (z = -1.0..+2.9, spanning river z=-0.34..+2.48 with iron culvert grate!)
		_st_tiled_box(st_side, Vector3(1.7, 5.2, 0.72), Vector3(wx, UPPER_Y + 0.90, -0.68), 2.0)
		_st_tiled_box(st_side, Vector3(1.7, 4.4, 0.56), Vector3(wx, LOWER_Y + 1.65, 2.74), 2.0)
		_st_tiled_box(st_side, Vector3(1.7, 3.65, 3.92), Vector3(wx, 1.78, 0.95), 2.0)
		_st_tiled_box(st_side, Vector3(1.95, 0.26, 3.96), Vector3(wx, 3.62, 0.95), 2.0)
		_st_tiled_box(st_side, Vector3(0.54, 0.72, 1.05), Vector3(in_x + sx * 0.28, 4.08, 0.1), 2.0)
		_st_tiled_box(st_side, Vector3(0.54, 0.72, 1.05), Vector3(in_x + sx * 0.28, 4.08, 2.0), 2.0)
		for gi in range(5):
			var gz: float = -0.05 + float(gi) * 0.56
			_st_tiled_box(st_cul_iron, Vector3(0.10, 1.48, 0.10), Vector3(in_x + sx * 0.12, -0.78, gz), 2.0)
		_st_tiled_box(st_cul_iron, Vector3(0.12, 0.10, 2.65), Vector3(in_x + sx * 0.12, -0.45, 1.07), 2.0)

		# Lower wall (z = +2.9..+19.4, h=3.8m above LOWER_Y -> top y=+2.60m, merlons to +3.30m)
		_st_tiled_box(st_side, Vector3(1.6, 3.8, 16.5), Vector3(wx, LOWER_Y + 1.9, 11.15), 2.0)
		_st_tiled_box(st_side, Vector3(1.9, 0.24, 16.5), Vector3(wx, LOWER_Y + 3.76, 11.15), 2.0)
		_st_tiled_box(st_side, Vector3(1.78, 0.20, 16.5), Vector3(wx, LOWER_Y + 1.95, 11.15), 2.0)
		var cz_l: float = 3.9
		while cz_l <= 18.6:
			_st_tiled_box(st_side, Vector3(0.54, 0.68, 1.02), Vector3(in_x + sx * 0.28, LOWER_Y + 4.18, cz_l), 2.0)
			cz_l += 2.0

		# NW/NE & SW/SE Corner Bastion Towers merged into side stone mesh!
		_st_tiled_box(st_side, Vector3(3.4, 7.6, 3.4), Vector3(wx, UPPER_Y + 3.8, -21.8), 2.0)
		_st_tiled_box(st_side, Vector3(3.76, 0.34, 3.76), Vector3(wx, UPPER_Y + 7.68, -21.8), 2.0)
		_st_tiled_box(st_side, Vector3(3.60, 0.24, 3.60), Vector3(wx, UPPER_Y + 4.0, -21.8), 2.0)

		_st_tiled_box(st_side, Vector3(3.2, 4.6, 3.2), Vector3(wx, LOWER_Y + 2.3, 19.6), 2.0)
		_st_tiled_box(st_side, Vector3(3.52, 0.30, 3.52), Vector3(wx, LOWER_Y + 4.66, 19.6), 2.0)
		_st_tiled_box(st_side, Vector3(3.38, 0.22, 3.38), Vector3(wx, LOWER_Y + 2.35, 19.6), 2.0)
		for mx_o in [-1.1, 1.1]:
			for mz_o in [-1.1, 1.1]:
				_st_tiled_box(st_side, Vector3(0.82, 0.62, 0.82), Vector3(wx + mx_o, LOWER_Y + 5.10, 19.6 + mz_o), 2.0)

		# Emissive wall torches along inner face of West & East walls + warm ground glow pools + batched halos (0 OmniLights!)
		var torch_specs: Array[Array] = [
			[-15.6, UPPER_Y],
			[-7.6, UPPER_Y],
			[6.2, LOWER_Y],
			[14.2, LOWER_Y],
		]
		for ts in torch_specs:
			var tz: float = float(ts[0])
			var ty: float = float(ts[1])
			var tx_in: float = in_x - sx * 0.16
			_st_tiled_box(st_cul_iron, Vector3(0.24, 0.42, 0.12), Vector3(tx_in, ty + 2.18, tz), 2.0)
			_st_tiled_box(st_tw_glow, Vector3(0.22, 0.34, 0.22), Vector3(tx_in, ty + 2.52, tz), 2.0)
			_halo_spots.append({"pos": Vector3(tx_in - sx * 0.12, ty + 2.56, tz), "scale": 1.65, "color": Color(1.0, 0.70, 0.26, 0.46)})
			_add_ground_glow_pool(pw, Vector3(in_x - sx * 1.45, ty, tz), 5.4, Color(1.0, 0.70, 0.28, 0.30))

		# Arrow-slit glow on inner face of SW/SE corner tower
		_st_tiled_box(st_tw_glow, Vector3(0.18, 0.62, 0.22), Vector3(wx - sx * 1.62, LOWER_Y + 2.85, 19.2), 2.0)

		# West wall uses shadow-lifted rim material + shadow OFF; East wall catches direct SE KeyLight so uses gentler perimeter_wall_lit!
		var side_sh := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if sx < 0.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var side_mat: Material = _mats["perimeter_wall"] if sx < 0.0 else _mats["perimeter_wall_lit"]
		_commit_st(pw, "Wall_%s_Merged" % tag, st_side, side_mat, side_sh)
		_commit_st(pw, "CulvertAndWallIron_%s" % tag, st_cul_iron, _mats["iron"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_commit_st(pw, "WallTorchesGlow_%s" % tag, st_tw_glow, _mats["torch_glow"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# 2. SOUTH FORTRESS CURTAIN WALL (merged into 1 mesh, 0 OmniLights, cast_shadow=OFF, LOS-verified h=1.52m at z=+19.4!)
	var st_south := SurfaceTool.new()
	st_south.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sp_s in [Vector2(-26.8, -4.8), Vector2(4.8, 26.8)]:
		var wlen_s: float = sp_s.y - sp_s.x
		var mx_s: float = (sp_s.x + sp_s.y) * 0.5
		_st_tiled_box(st_south, Vector3(wlen_s, 1.28, 1.20), Vector3(mx_s, LOWER_Y + 0.64, 19.4), 2.0)
		_st_tiled_box(st_south, Vector3(wlen_s, 0.16, 1.38), Vector3(mx_s, LOWER_Y + 1.26, 19.4), 2.0)
		var cx_s: float = sp_s.x + 1.0
		while cx_s <= sp_s.y - 0.8:
			_st_tiled_box(st_south, Vector3(0.98, 0.28, 0.52), Vector3(cx_s, LOWER_Y + 1.44, 19.4), 2.0)
			cx_s += 2.0
	_commit_st(pw, "Wall_South_Merged", st_south, _mats["perimeter_wall_lit"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# 3. SOUTH GATEHOUSE (x = 0.0, z = +19.4): Warm lantern-lit twin towers (h=3.35m) + Stone Arch (h=2.45m) + Closed Oak-Iron Double Gate
	var st_gate_stone := SurfaceTool.new()
	st_gate_stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_gate_iron := SurfaceTool.new()
	st_gate_iron.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_gate_glow := SurfaceTool.new()
	st_gate_glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_gate_ban := SurfaceTool.new()
	st_gate_ban.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sx in [-1.0, 1.0]:
		var tx: float = sx * 4.20
		_st_tiled_box(st_gate_stone, Vector3(2.5, 3.35, 2.5), Vector3(tx, LOWER_Y + 1.675, 19.5), 2.0)
		_st_tiled_box(st_gate_stone, Vector3(2.80, 0.26, 2.80), Vector3(tx, LOWER_Y + 3.38, 19.5), 2.0)
		_st_tiled_box(st_gate_stone, Vector3(2.64, 0.18, 2.64), Vector3(tx, LOWER_Y + 1.72, 19.5), 2.0)
		for mx_o in [-0.84, 0.84]:
			for mz_o in [-0.84, 0.84]:
				_st_tiled_box(st_gate_stone, Vector3(0.64, 0.42, 0.64), Vector3(tx + mx_o, LOWER_Y + 3.70, 19.5 + mz_o), 2.0)
		_st_tiled_box(st_gate_stone, Vector3(0.65, 2.05, 1.60), Vector3(sx * 2.58, LOWER_Y + 1.025, 19.4), 2.0)
		# Bright warm emissive gatehouse sconces + halos + warm ground glow pools illuminating Cedric & Roland (0 OmniLights!)
		var lx: float = tx - sx * 0.65
		_st_tiled_box(st_gate_glow, Vector3(0.28, 0.42, 0.24), Vector3(lx, LOWER_Y + 1.72, 18.18), 2.0)
		_st_tiled_box(st_gate_iron, Vector3(0.36, 0.08, 0.32), Vector3(lx, LOWER_Y + 1.96, 18.18), 2.0)
		_st_tiled_box(st_gate_iron, Vector3(0.32, 0.06, 0.28), Vector3(lx, LOWER_Y + 1.48, 18.18), 2.0)
		_halo_spots.append({"pos": Vector3(lx, LOWER_Y + 1.74, 18.02), "scale": 2.05, "color": Color(1.0, 0.72, 0.28, 0.56)})
		_add_ground_glow_pool(pw, Vector3(sx * 3.10, LOWER_Y, 17.20), 5.4, Color(1.0, 0.74, 0.34, 0.36))
		_st_tiled_box(st_gate_ban, Vector3(0.60, 1.45, 0.06), Vector3(tx, LOWER_Y + 2.35, 18.20), 2.0)
		# Additional south curtain wall torches at x=+-14.5
		_st_tiled_box(st_gate_glow, Vector3(0.22, 0.30, 0.20), Vector3(sx * 14.5, LOWER_Y + 1.15, 18.72), 2.0)
		_halo_spots.append({"pos": Vector3(sx * 14.5, LOWER_Y + 1.18, 18.58), "scale": 1.45, "color": Color(1.0, 0.70, 0.26, 0.40)})
		_add_ground_glow_pool(pw, Vector3(sx * 14.5, LOWER_Y, 17.6), 4.6, Color(1.0, 0.70, 0.28, 0.26))

	_add_ground_glow_pool(pw, Vector3(0.0, LOWER_Y, 17.40), 6.2, Color(1.0, 0.74, 0.36, 0.32))

	_st_tiled_box(st_gate_stone, Vector3(5.9, 0.50, 1.50), Vector3(0.0, LOWER_Y + 2.18, 19.4), 2.0)
	_st_tiled_box(st_gate_stone, Vector3(6.2, 0.16, 1.68), Vector3(0.0, LOWER_Y + 2.48, 19.4), 2.0)
	_st_tiled_box(st_gate_stone, Vector3(0.62, 0.36, 1.56), Vector3(-2.08, LOWER_Y + 1.84, 19.4), 2.0)
	_st_tiled_box(st_gate_stone, Vector3(0.62, 0.36, 1.56), Vector3(2.08, LOWER_Y + 1.84, 19.4), 2.0)
	_st_tiled_box(st_gate_stone, Vector3(0.56, 0.60, 1.74), Vector3(0.0, LOWER_Y + 2.22, 19.4), 2.0)
	for m_x in [-2.1, -0.9, 0.9, 2.1]:
		_st_tiled_box(st_gate_stone, Vector3(0.60, 0.22, 0.46), Vector3(m_x, LOWER_Y + 2.66, 19.4), 2.0)
	_commit_st(pw, "SouthGatehouse_Stone", st_gate_stone, _mats["gate_stone"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_commit_st(pw, "SouthGate_Banners", st_gate_ban, _mats["banner"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Closed Heavy Oak Double Gate Leaves + Forged Wrought-Iron Straps & Studs
	var st_gate_wood := SurfaceTool.new()
	st_gate_wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_tiled_box(st_gate_wood, Vector3(2.24, 2.00, 0.26), Vector3(-1.14, LOWER_Y + 1.00, 19.35), 1.8)
	_st_tiled_box(st_gate_wood, Vector3(2.24, 2.00, 0.26), Vector3(1.14, LOWER_Y + 1.00, 19.35), 1.8)
	_commit_st(pw, "SouthGate_TimberDoors", st_gate_wood, _mats["gate_wood"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	_st_tiled_box(st_gate_iron, Vector3(0.14, 2.02, 0.34), Vector3(0.0, LOWER_Y + 1.01, 19.35), 2.0)
	for sy in [0.32, 1.00, 1.66]:
		_st_tiled_box(st_gate_iron, Vector3(4.56, 0.14, 0.34), Vector3(0.0, LOWER_Y + sy, 19.35), 2.0)
	for sx_r in [-0.46, 0.46]:
		_st_tiled_box(st_gate_iron, Vector3(0.20, 0.22, 0.38), Vector3(sx_r, LOWER_Y + 1.00, 19.35), 2.0)

	_commit_st(pw, "SouthGate_IronDetails", st_gate_iron, _mats["iron"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_commit_st(pw, "SouthGate_EmissiveLanterns", st_gate_glow, _mats["torch_glow"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# 4. CONTINUOUS PERIMETER BOUNDARY COLLIDERS (segmented <=10m logically, 100% blocks leaving map!)
	for z_seg in [-16.0, -6.0, 4.0, 14.0]:
		_add_box_collider(Vector3(1.8, 7.0, 10.2), Vector3(-28.2, 1.0, z_seg))
		_add_box_collider(Vector3(1.8, 7.0, 10.2), Vector3(28.2, 1.0, z_seg))
	for x_seg in [-24.0, -14.4, -4.8, 4.8, 14.4, 24.0]:
		_add_box_collider(Vector3(10.0, 7.0, 1.6), Vector3(x_seg, 1.0, -21.2))
		_add_box_collider(Vector3(10.0, 7.0, 1.8), Vector3(x_seg, 0.5, 18.8))
