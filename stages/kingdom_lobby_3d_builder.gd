extends Node3D

const TEX_DIR := "res://assets/textures/hd2d/"
const PerfOpt := preload("res://scenes/buildings/_shared/building_perf_optimizer.gd")
const StreetMeshes := preload("res://stages/kingdom_street_3d_meshes.gd")

const UPPER_Y := 0.0
const LOWER_Y := -1.2

const STAIR_Z_TOP := -1.0
const STAIR_Z_BOT := 2.6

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
	_build_north_castle_rampart()
	_build_distant_citadel_backdrop()
	_build_all_townhouses()
	_build_fountain()
	_build_streetlamps_and_braziers()
	_build_plaza_life()
	_commit_street_lot_cells()
	_build_night_trees()
	_build_foreground_eaves()
	_build_dust_motes()
	_build_night_mist()
	_build_perimeter_walls()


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

	for w in _mist_wisps:
		var wsp := w["sprite"] as Sprite3D
		var wbase := w["base"] as Vector3
		var wph := float(w["phase"])
		var wspd := float(w["speed"])
		wsp.position.x = wbase.x + sin(_time_accum * wspd * 0.3 + wph) * 2.0
		wsp.modulate.a = 0.025 + 0.015 * sin(_time_accum * 0.65 + wph)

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
	var glow_tex := _load_tex("soft_glow.png")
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
	q.size = Vector2(size, size)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = mat
	mi.position = Vector3(world_pos.x, world_pos.y + 0.035, world_pos.z)
	mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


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
	_mats["cobble_upper"] = _make_pbr_mat("cobblestone_albedo.png", "cobblestone_normal.png", "", Vector2(2.0, 2.3), 0.76, 1.15)
	_mats["cobble_lower"] = _make_pbr_mat("cobblestone_albedo.png", "cobblestone_normal.png", "", Vector2(2.0, 1.5), 0.76, 1.15)
	_mats["sidewalk"] = _make_pbr_mat("sidewalk_albedo.png", "sidewalk_normal.png", "", Vector2(18.0, 1.0), 0.74, 1.1)
	_mats["sidewalk_lot"] = _make_pbr_mat("sidewalk_albedo.png", "sidewalk_normal.png", "", Vector2(2.4, 1.0), 0.74, 1.1)
	_mats["sidewalk_mid"] = _make_pbr_mat("sidewalk_albedo.png", "sidewalk_normal.png", "", Vector2(2.0, 1.0), 0.74, 1.1)
	_mats["castle_stone"] = _make_pbr_mat("castle_stone_albedo.png", "castle_stone_normal.png", "", Vector2(3.0, 2.0), 0.82, 1.25)
	_mats["castle_step"] = _make_pbr_mat("castle_stone_albedo.png", "castle_stone_normal.png", "", Vector2(2.0, 0.5), 0.78, 1.1)
	_mats["roof_slate"] = _make_pbr_mat("roof_slate_albedo.png", "roof_slate_normal.png", "", Vector2(2.4, 1.6), 0.78, 1.2)
	_mats["roof_crimson"] = _make_pbr_mat("roof_crimson_albedo.png", "roof_slate_normal.png", "", Vector2(2.4, 1.6), 0.78, 1.1)
	_mats["wood"] = _make_pbr_mat("wood_planks_albedo.png", "", "", Vector2(1.0, 1.0), 0.84)

	var door_wood := _make_pbr_mat("wood_planks_albedo.png", "", "", Vector2(1.0, 1.4), 0.88)
	door_wood.albedo_color = Color(0.28, 0.18, 0.12, 1.0)
	_mats["door_wood"] = door_wood

	var prom := _make_pbr_mat("sidewalk_albedo.png", "sidewalk_normal.png", "", Vector2(3.0, 9.0), 0.72, 1.05)
	prom.albedo_color = Color(0.92, 0.88, 0.82, 1.0)
	_mats["promenade"] = prom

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

	var trim := _make_pbr_mat("castle_stone_albedo.png", "castle_stone_normal.png", "", Vector2(2.5, 0.8), 0.82, 1.05)
	trim.albedo_color = Color(0.76, 0.72, 0.76, 1.0)
	_mats["trim_stone"] = trim

	var dark_stone := _make_pbr_mat("castle_stone_albedo.png", "castle_stone_normal.png", "", Vector2(2.0, 2.0), 0.88, 1.1)
	dark_stone.albedo_color = Color(0.22, 0.21, 0.28, 1.0)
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

	var banner := StandardMaterial3D.new()
	banner.albedo_color = Color(0.38, 0.10, 0.14, 1.0)
	banner.roughness = 0.95
	banner.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats["banner"] = banner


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

	# Subdivided 10m x 5.75m upper ground tiles (6x4 grid) so each mesh has a compact AABB for <= 8 OmniLight3D budget
	var upper_x: Array[float] = [-25.0, -15.0, -5.0, 5.0, 15.0, 25.0]
	var upper_z: Array[float] = [-21.125, -15.375, -9.625, -3.875]
	for cx in upper_x:
		for cz in upper_z:
			var plane := PlaneMesh.new()
			plane.size = Vector2(10.0, 5.75)
			var mi := MeshInstance3D.new()
			mi.mesh = plane
			mi.material_override = _mats["cobble_upper"]
			mi.position = Vector3(cx, UPPER_Y, cz)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ground_root.add_child(mi)
	_add_box_collider(Vector3(60.0, 1.0, 23.0), Vector3(0.0, UPPER_Y - 0.5, -12.5))

	# Subdivided 10m x 3.725m lower ground tiles (6x4 grid)
	var lower_z: Array[float] = [4.4625, 8.1875, 11.9125, 15.6375]
	for cx in upper_x:
		for cz in lower_z:
			var plane := PlaneMesh.new()
			plane.size = Vector2(10.0, 3.725)
			var mi := MeshInstance3D.new()
			mi.mesh = plane
			mi.material_override = _mats["cobble_lower"]
			mi.position = Vector3(cx, LOWER_Y, cz)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ground_root.add_child(mi)
	_add_box_collider(Vector3(60.0, 1.0, 15.0), Vector3(0.0, LOWER_Y - 0.5, 10.1))

	var wall_segments: Array[Vector2] = [
		Vector2(-30.0, -26.5),
		Vector2(-23.5, -3.0),
		Vector2(3.0, 23.5),
		Vector2(26.5, 30.0),
	]
	for seg in wall_segments:
		var x0: float = seg.x
		var x1: float = seg.y
		var seg_w: float = x1 - x0
		var mid_x: float = (x0 + x1) * 0.5
		_add_box_mesh(ground_root, Vector3(seg_w, 1.35, 3.6), Vector3(mid_x, -0.675, 0.8), _mats["castle_stone"])
		_add_box_mesh(ground_root, Vector3(seg_w, 0.16, 0.36), Vector3(mid_x, 0.04, -0.88), _mats["trim_stone"])
		_add_box_collider(Vector3(seg_w, 2.4, 3.6), Vector3(mid_x, 0.0, 0.8))

	_build_staircase(ground_root, 0.0, 6.0)
	_build_staircase(ground_root, -25.0, 3.0)
	_build_staircase(ground_root, 25.0, 3.0)


func _build_plaza_ground_details() -> void:
	var pg := Node3D.new()
	pg.name = "PlazaFloorDetails"
	add_child(pg)

	# Central Ceremonial Stone Promenade leading from stairs past Fountain straight to Dungeon Portal
	_add_box_mesh(pg, Vector3(4.8, 0.036, 18.2), Vector3(0.0, UPPER_Y + 0.018, -10.1), _mats["promenade"], Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box_mesh(pg, Vector3(0.24, 0.07, 18.2), Vector3(-2.48, UPPER_Y + 0.035, -10.1), _mats["trim_stone"], Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box_mesh(pg, Vector3(0.24, 0.07, 18.2), Vector3(2.48, UPPER_Y + 0.035, -10.1), _mats["trim_stone"], Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Central Fountain Plaza Stone Medallion
	_add_box_mesh(pg, Vector3(6.2, 0.04, 6.2), Vector3(0.0, UPPER_Y + 0.020, -5.8), _mats["trim_stone"], Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box_mesh(pg, Vector3(5.6, 0.05, 5.6), Vector3(0.0, UPPER_Y + 0.026, -5.8), _mats["promenade"], Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Lower terrace center stone walkway extending south of stairs
	_add_box_mesh(pg, Vector3(5.2, 0.036, 11.4), Vector3(0.0, LOWER_Y + 0.018, 8.3), _mats["promenade"], Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box_mesh(pg, Vector3(0.24, 0.07, 11.4), Vector3(-2.68, LOWER_Y + 0.035, 8.3), _mats["trim_stone"], Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box_mesh(pg, Vector3(0.24, 0.07, 11.4), Vector3(2.68, LOWER_Y + 0.035, 8.3), _mats["trim_stone"], Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _build_staircase(parent: Node3D, center_x: float, width: float) -> void:
	var stair_grp := Node3D.new()
	stair_grp.name = "Stair_%d" % roundi(center_x)
	parent.add_child(stair_grp)
	var steps: int = 8
	var z_span: float = STAIR_Z_BOT - STAIR_Z_TOP
	var dz: float = z_span / float(steps)
	var dy: float = (UPPER_Y - LOWER_Y) / float(steps)
	for i in steps:
		var step_y_top: float = UPPER_Y - float(i) * dy
		var step_h: float = step_y_top - LOWER_Y
		var sz: float = STAIR_Z_TOP + (float(i) + 0.5) * dz
		if step_h > 0.05:
			_add_box_mesh(stair_grp, Vector3(width, step_h, dz + 0.04), Vector3(center_x, LOWER_Y + step_h * 0.5, sz), _mats["castle_step"])

	var rail_angle: float = atan2(UPPER_Y - LOWER_Y, z_span)
	var rail_dy: float = UPPER_Y - LOWER_Y
	var rail_len: float = sqrt(z_span * z_span + rail_dy * rail_dy) + 0.25
	var rail_sides: Array[float] = [-1.0, 1.0]
	for side in rail_sides:
		var rx: float = center_x + side * (width * 0.5 + 0.18)
		_add_box_mesh(stair_grp, Vector3(0.32, 0.65, rail_len), Vector3(rx, -0.28, 0.8), _mats["trim_stone"], Vector3(rad_to_deg(rail_angle), 0.0, 0.0))
		_add_box_collider(Vector3(0.35, 1.4, rail_len), Vector3(rx, 0.0, 0.8))

	PerfOpt.merge_static_meshes(stair_grp, "Town_Stair_%d" % roundi(center_x))

	var thick: float = 0.30
	var ramp_center := Vector3(
		center_x,
		(UPPER_Y + LOWER_Y) * 0.5 - thick * 0.5 * cos(rail_angle),
		(STAIR_Z_TOP + STAIR_Z_BOT) * 0.5 - thick * 0.5 * sin(rail_angle)
	)
	_add_box_collider(Vector3(width, thick, rail_len), ramp_center, Vector3(rail_angle, 0.0, 0.0))


func _build_sidewalks() -> void:
	var sw_root := Node3D.new()
	sw_root.name = "Sidewalks"
	add_child(sw_root)

	# Split 54m sidewalks into 7 per-lot segments aligned to lot boundaries so NO segment exceeds 8 OmniLight3D even while player walks
	var segs: Array[Dictionary] = [
		{"x": -22.0, "w": 10.0, "mat": "sidewalk_lot"},
		{"x": -13.5, "w": 7.0, "mat": "sidewalk_lot"},
		{"x": -6.5, "w": 7.0, "mat": "sidewalk_lot"},
		{"x": 0.0, "w": 6.0, "mat": "sidewalk_mid"},
		{"x": 6.5, "w": 7.0, "mat": "sidewalk_lot"},
		{"x": 13.5, "w": 7.0, "mat": "sidewalk_lot"},
		{"x": 22.0, "w": 10.0, "mat": "sidewalk_lot"},
	]
	for seg in segs:
		var sx: float = float(seg["x"])
		var sw: float = float(seg["w"])
		var smat: Material = _mats[str(seg["mat"])]
		_add_box_mesh(sw_root, Vector3(sw, 0.14, 1.7), Vector3(sx, UPPER_Y + 0.05, -11.95), smat)
		_add_box_mesh(sw_root, Vector3(sw, 0.14, 1.7), Vector3(sx, LOWER_Y + 0.05, 8.05), smat)


func _build_north_castle_rampart() -> void:
	var cr := Node3D.new()
	cr.name = "NorthCastleRampart"
	add_child(cr)

	var cr_w := Node3D.new()
	cr_w.name = "RampartWest"
	cr.add_child(cr_w)
	var cr_e := Node3D.new()
	cr_e.name = "RampartEast"
	cr.add_child(cr_e)

	_add_box_mesh(cr_w, Vector3(24.0, 6.2, 2.4), Vector3(-16.0, 3.1, -22.2), _mats["castle_stone"])
	_add_box_mesh(cr_e, Vector3(24.0, 6.2, 2.4), Vector3(16.0, 3.1, -22.2), _mats["castle_stone"])
	_add_box_mesh(cr_e, Vector3(8.5, 2.6, 2.6), Vector3(0.0, 5.4, -22.1), _mats["castle_stone"])

	for cx in range(-26, 28, 2):
		if absi(cx) > 2:
			var target_half := cr_w if cx < 0 else cr_e
			_add_box_mesh(target_half, Vector3(1.1, 0.85, 0.55), Vector3(float(cx), 6.6, -21.2), _mats["trim_stone"], Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	var tower_xs: Array[float] = [-4.6, 4.6]
	for sx in tower_xs:
		var target_half := cr_w if sx < 0.0 else cr_e
		_add_box_mesh(target_half, Vector3(2.8, 8.2, 2.8), Vector3(sx, 4.1, -21.2), _mats["castle_stone"])
		_add_box_mesh(target_half, Vector3(3.1, 0.35, 3.1), Vector3(sx, 8.3, -21.2), _mats["trim_stone"], Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box_mesh(target_half, Vector3(0.65, 2.2, 0.08), Vector3(sx, 4.8, -19.75), _mats["banner"], Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box_mesh(target_half, Vector3(0.28, 0.42, 0.24), Vector3(sx, 2.2, -19.7), _mats["lantern_glow"], Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box_collider(Vector3(2.8, 6.0, 2.8), Vector3(sx, 3.0, -21.2))

	PerfOpt.merge_static_meshes(cr_w, "Town_NorthRampart_W")
	PerfOpt.merge_static_meshes(cr_e, "Town_NorthRampart_E")


func _build_distant_citadel_backdrop() -> void:
	var bg := Node3D.new()
	bg.name = "DistantCitadelBackdrop"
	add_child(bg)

	# Dark inner archway corridor & wrought-iron portcullis behind the Dungeon Gate
	_add_box_mesh(bg, Vector3(9.0, 0.25, 6.0), Vector3(0.0, 0.02, -23.5), _mats["dark_stone"], Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box_mesh(bg, Vector3(1.2, 6.0, 6.5), Vector3(-4.0, 3.0, -24.2), _mats["dark_stone"], Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box_mesh(bg, Vector3(1.2, 6.0, 6.5), Vector3(4.0, 3.0, -24.2), _mats["dark_stone"], Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for bar_i in range(-3, 4):
		_add_box_mesh(bg, Vector3(0.10, 2.1, 0.10), Vector3(float(bar_i) * 0.78, 3.55, -22.2), _mats["iron"], Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Towering distant gothic cathedral keep & pointed spires behind the rampart (replaces empty blue void)
	var citadel_specs: Array[Dictionary] = [
		{"x": -11.5, "z": -28.0, "w": 6.5, "h": 11.5, "d": 4.2, "spire_h": 4.2},
		{"x": -4.2, "z": -29.5, "w": 5.4, "h": 13.5, "d": 4.6, "spire_h": 5.4},
		{"x": 0.0, "z": -30.5, "w": 8.4, "h": 15.0, "d": 5.2, "spire_h": 6.2},
		{"x": 4.6, "z": -29.0, "w": 5.2, "h": 12.8, "d": 4.4, "spire_h": 4.8},
		{"x": 12.0, "z": -27.8, "w": 6.8, "h": 11.0, "d": 4.2, "spire_h": 3.8},
	]
	var spire_mat := StandardMaterial3D.new()
	spire_mat.albedo_color = Color(0.08, 0.08, 0.14, 1.0)
	spire_mat.roughness = 0.9

	var win_glow := StandardMaterial3D.new()
	win_glow.albedo_color = Color(0.95, 0.62, 0.24, 1.0)
	win_glow.emission_enabled = true
	win_glow.emission = Color(1.0, 0.56, 0.18, 1.0)
	win_glow.emission_energy_multiplier = 0.95

	for cs in citadel_specs:
		var cx: float = float(cs["x"])
		var cz: float = float(cs["z"])
		var cw: float = float(cs["w"])
		var ch: float = float(cs["h"])
		var cd: float = float(cs["d"])
		var sh: float = float(cs["spire_h"])

		_add_box_mesh(bg, Vector3(cw, ch, cd), Vector3(cx, ch * 0.5, cz), _mats["dark_stone"], Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

		var cone := CylinderMesh.new()
		cone.top_radius = 0.08
		cone.bottom_radius = cw * 0.48
		cone.height = sh
		cone.radial_segments = 6
		var spire_mi := MeshInstance3D.new()
		spire_mi.mesh = cone
		spire_mi.material_override = spire_mat
		spire_mi.position = Vector3(cx, ch + sh * 0.5, cz)
		spire_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bg.add_child(spire_mi)

		# Warm glowing cathedral lancet windows
		var wxs: Array[float] = [-cw * 0.22, cw * 0.22]
		for wx in wxs:
			_add_box_mesh(bg, Vector3(0.42, 1.65, 0.12), Vector3(cx + wx, ch * 0.66, cz + cd * 0.51), win_glow, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Distant mountain ridge silhouettes + forest trees behind the walls
	var ridge_mat := StandardMaterial3D.new()
	ridge_mat.albedo_color = Color(0.045, 0.05, 0.09, 1.0)
	ridge_mat.roughness = 0.95
	var ridge_xs: Array[float] = [-24.0, -10.0, 8.0, 24.0]
	for rx in ridge_xs:
		_add_box_mesh(bg, Vector3(22.0, 9.5, 4.0), Vector3(rx, 4.2, -34.0), ridge_mat, Vector3(0.0, 0.0, 8.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	var bg_trees: Array[Vector3] = [
		Vector3(-22.0, 0.0, -25.0),
		Vector3(-15.5, 0.0, -25.4),
		Vector3(-7.8, 0.0, -25.2),
		Vector3(7.8, 0.0, -25.2),
		Vector3(15.5, 0.0, -25.4),
		Vector3(22.0, 0.0, -25.0),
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

	# Soft Harvest Moon high in the background night sky
	var moon_mat := StandardMaterial3D.new()
	moon_mat.albedo_color = Color(0.98, 0.92, 0.78, 1.0)
	moon_mat.emission_enabled = true
	moon_mat.emission = Color(0.96, 0.88, 0.68, 1.0)
	moon_mat.emission_energy_multiplier = 1.45
	moon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var moon_sph := SphereMesh.new()
	moon_sph.radius = 1.65
	moon_sph.height = 3.3
	moon_sph.radial_segments = 18
	moon_sph.rings = 10
	var moon_mi := MeshInstance3D.new()
	moon_mi.mesh = moon_sph
	moon_mi.material_override = moon_mat
	moon_mi.position = Vector3(11.5, 13.8, -33.5)
	moon_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bg.add_child(moon_mi)
	PerfOpt.merge_static_meshes(bg, "Town_DistantCitadel")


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

	# Tahap 16C-1/16C-2: 3D Moonlit Fountain stonework merged into Super-Atlas cell N_C2 (+0 DC)
	# Supports env FOUNTAIN_WIDE_PREVIEW=1 solely for non-destructive before/after screenshot comparison (req 6)
	var wide_opt: bool = (OS.get_environment("FOUNTAIN_WIDE_PREVIEW") == "1")
	StreetMeshes.append_fountain_stone_to_cell(_street_cells, f.position, wide_opt)
	StreetMeshes.build_fountain_water_nodes(f, wide_opt)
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
		{"pos": Vector3(-24.2, LOWER_Y, 8.85), "light": false, "energy": 0.0, "light_off": Vector3.ZERO},
	]

	var halo_tex := _load_tex("soft_glow.png")

	for p in placements:
		var pos: Vector3 = p["pos"] as Vector3
		StreetMeshes.append_streetlamp_to_cell(_street_cells, pos)
		_add_cylinder_collider(0.22, 2.8, pos + Vector3(0.0, 1.4, 0.0))
		StreetMeshes.append_contact_shadow_to_cell(_street_cells, pos, 0.95, 0.85)

		if halo_tex != null:
			var halo := Sprite3D.new()
			halo.texture = halo_tex
			halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			halo.pixel_size = 0.015
			halo.modulate = Color(1.0, 0.72, 0.28, 0.40)
			halo.position = pos + Vector3(0.0, 2.40, 0.06)
			halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lamps_root.add_child(halo)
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

	# Tahap 16C-2: Ornamental Terrace & Garden Railings (split per lot cell, thin iron bars cast_shadow = OFF!)
	var fence_spans: Array[Array] = [
		[-22.8, -15.62, UPPER_Y, -0.84],
		[-15.38, -5.12, UPPER_Y, -0.84],
		[-4.88, -3.40, UPPER_Y, -0.84],
		[3.40, 4.88, UPPER_Y, -0.84],
		[5.12, 15.38, UPPER_Y, -0.84],
		[15.62, 22.8, UPPER_Y, -0.84],
		[-24.2, -20.6, LOWER_Y, 13.6],
		[20.6, 24.2, LOWER_Y, 13.6],
	]
	for fs in fence_spans:
		StreetMeshes.append_terrace_fence_span_to_cell(_street_cells, float(fs[0]), float(fs[1]), float(fs[2]), float(fs[3]))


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
		Vector3(-26.2, LOWER_Y, 5.2),
		Vector3(25.4, LOWER_Y, 12.8),
		Vector3(25.4, LOWER_Y, 5.8),
	]
	var variant_order: Array[int] = [0, 1, 1, 0, 1, 0, 0, 1, 0, 1, 1, 0]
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

	var spark_quad := QuadMesh.new()
	spark_quad.size = Vector2(0.065, 0.065)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = spark_quad
	mm.instance_count = 36
	_motes_mm = mm

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "FirefliesMultiMesh"
	mmi.multimesh = mm
	mmi.material_override = spark_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes_root.add_child(mmi)

	var rng := RandomNumberGenerator.new()
	rng.seed = 918273

	for i in 36:
		var bx: float = rng.randf_range(-24.0, 24.0)
		var bz: float = rng.randf_range(-17.0, 11.5)
		var by: float = get_ground_y_for_z(bz) + rng.randf_range(0.6, 2.9)
		var base := Vector3(bx, by, bz)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, base))
		_motes.append({
			"base": base,
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.5, 1.25),
		})


func _build_night_mist() -> void:
	var mist_root := Node3D.new()
	mist_root.name = "GroundMistRibbons"
	add_child(mist_root)
	var glow_tex := _load_tex("soft_glow.png")
	var rng := RandomNumberGenerator.new()
	rng.seed = 30491

	for i in 12:
		var sp := Sprite3D.new()
		sp.texture = glow_tex
		sp.pixel_size = rng.randf_range(0.07, 0.11)
		sp.modulate = Color(0.46, 0.54, 0.72, 0.035)
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bx: float = rng.randf_range(-22.0, 22.0)
		var bz: float = rng.randf_range(-18.0, 12.0)
		var by: float = get_ground_y_for_z(bz) + 0.14
		var base := Vector3(bx, by, bz)
		sp.position = base
		sp.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		mist_root.add_child(sp)
		_mist_wisps.append({
			"sprite": sp,
			"base": base,
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.35, 0.75),
		})


func _build_perimeter_walls() -> void:
	_add_box_collider(Vector3(1.0, 6.0, 42.0), Vector3(-27.8, 1.0, -4.0))
	_add_box_collider(Vector3(1.0, 6.0, 42.0), Vector3(27.8, 1.0, -4.0))
	_add_box_collider(Vector3(58.0, 6.0, 1.0), Vector3(0.0, 1.0, -21.2))
	_add_box_collider(Vector3(58.0, 6.0, 1.0), Vector3(0.0, 0.0, 14.8))
