extends Node3D

const TEX_DIR := "res://assets/textures/hd2d/"
const ARENA_HALF := 20.0

var _mats: Dictionary = {}
var _embers: Array[Dictionary] = []
var _time_accum: float = 0.0
var _collider_body: StaticBody3D


func get_playable_bounds() -> Rect2:
	return Rect2(-ARENA_HALF, -ARENA_HALF, ARENA_HALF * 2.0, ARENA_HALF * 2.0)


func _process(delta: float) -> void:
	_time_accum += delta
	for e in _embers:
		var sp := e["sprite"] as Sprite3D
		var base := e["base"] as Vector3
		var ph := float(e["phase"])
		var spd := float(e["speed"])
		sp.position.x = base.x + sin(_time_accum * spd + ph) * 0.65
		sp.position.y = base.y + fmod(_time_accum * 0.45 + ph, 2.8)
		sp.position.z = base.z + cos(_time_accum * spd * 0.8 + ph) * 0.55
		sp.modulate.a = 0.28 + 0.36 * absf(sin(_time_accum * 1.8 + ph))


func _load_prop_tex(filename: String) -> Texture2D:
	var path: String = TEX_DIR + "props/" + filename
	var tex := load(path) as Texture2D
	if tex != null and tex.get_width() >= 16:
		return tex
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img != null and not img.is_empty():
		return ImageTexture.create_from_image(img)
	return tex


func _add_shrine_prop(parent: Node3D, filename: String, world_pos: Vector3, target_height: float, flip_h: bool = false) -> Sprite3D:
	var tex := _load_prop_tex(filename)
	var sp := Sprite3D.new()
	sp.texture = tex
	var th: int = tex.get_height() if tex != null else 160
	sp.pixel_size = target_height / float(maxi(1, th))
	sp.position = Vector3(world_pos.x, world_pos.y + target_height * 0.5, world_pos.z)
	sp.shaded = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.flip_h = flip_h
	parent.add_child(sp)
	return sp


func _load_tex(filename: String) -> Texture2D:
	var path: String = TEX_DIR + filename
	var tex := load(path) as Texture2D
	if tex != null and tex.get_width() >= 16:
		return tex
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img != null and not img.is_empty():
		return ImageTexture.create_from_image(img)
	return tex


func configure_stage(stage: StageData) -> void:
	for child in get_children():
		child.queue_free()
	_embers.clear()
	_mats.clear()

	var g_tint := stage.ground_tint if stage != null else Color.WHITE
	var o_tint := stage.obstacle_tint if stage != null else Color.WHITE
	var l_col := stage.lantern_light_color if stage != null else Color(1.0, 0.62, 0.36, 1.0)
	var acc_col := stage.accent_color if stage != null else Color(0.76, 0.42, 0.98, 1.0)
	var layout := stage.layout_style if stage != null else &"shrine"

	_init_materials(g_tint, o_tint, l_col, acc_col)

	_collider_body = StaticBody3D.new()
	_collider_body.name = "ArenaColliders"
	_collider_body.collision_layer = 1
	_collider_body.collision_mask = 0
	add_child(_collider_body)

	_build_ground_chunks()
	_build_center_seal()
	_build_perimeter_and_gates()
	_build_layout_landmarks(layout, l_col)
	_build_spirit_embers(acc_col)


func _init_materials(g_tint: Color, o_tint: Color, l_col: Color, acc_col: Color) -> void:
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_texture = _load_tex("shrine_stone_albedo.png")
	floor_mat.albedo_color = g_tint
	floor_mat.normal_enabled = true
	floor_mat.normal_texture = _load_tex("shrine_stone_normal.png")
	floor_mat.normal_scale = 1.6
	floor_mat.roughness = 0.62
	floor_mat.uv1_scale = Vector3(3.5, 3.5, 1.0)
	floor_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_mats["floor"] = floor_mat

	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_texture = _load_tex("castle_stone_albedo.png")
	wall_mat.albedo_color = o_tint
	wall_mat.normal_enabled = true
	wall_mat.normal_texture = _load_tex("castle_stone_normal.png")
	wall_mat.normal_scale = 1.5
	wall_mat.roughness = 0.78
	wall_mat.uv1_scale = Vector3(2.5, 1.5, 1.0)
	wall_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_mats["wall"] = wall_mat

	var torii_mat := StandardMaterial3D.new()
	torii_mat.albedo_color = Color(0.56, 0.12, 0.16, 1.0).lerp(o_tint, 0.25)
	torii_mat.roughness = 0.55
	_mats["torii"] = torii_mat

	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_texture = _load_tex("roof_slate_albedo.png")
	roof_mat.roughness = 0.72
	roof_mat.uv1_scale = Vector3(2.0, 1.5, 1.0)
	roof_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_mats["roof"] = roof_mat

	var lantern_mat := StandardMaterial3D.new()
	lantern_mat.albedo_color = l_col
	lantern_mat.emission_enabled = true
	lantern_mat.emission = l_col
	lantern_mat.emission_energy_multiplier = 2.4
	_mats["lantern"] = lantern_mat

	var seal_mat := StandardMaterial3D.new()
	seal_mat.albedo_color = acc_col
	seal_mat.emission_enabled = true
	seal_mat.emission = acc_col
	seal_mat.emission_energy_multiplier = 1.65
	_mats["seal"] = seal_mat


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


func _add_box_collider(size: Vector3, pos: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = pos
	_collider_body.add_child(cs)


func _build_ground_chunks() -> void:
	var g_root := Node3D.new()
	g_root.name = "GroundChunks"
	add_child(g_root)

	var chunks: Array[float] = [-16.0, 0.0, 16.0]
	for cx in chunks:
		for cz in chunks:
			var plane := PlaneMesh.new()
			plane.size = Vector2(16.0, 16.0)
			var mi := MeshInstance3D.new()
			mi.mesh = plane
			mi.material_override = _mats["floor"]
			mi.position = Vector3(cx, 0.0, cz)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g_root.add_child(mi)
	_add_box_collider(Vector3(50.0, 1.0, 50.0), Vector3(0.0, -0.5, 0.0))


func _build_center_seal() -> void:
	var outer := TorusMesh.new()
	outer.inner_radius = 2.65
	outer.outer_radius = 2.82
	outer.rings = 36
	var outer_mi := MeshInstance3D.new()
	outer_mi.mesh = outer
	outer_mi.material_override = _mats["seal"]
	outer_mi.position = Vector3(0.0, 0.03, 0.0)
	outer_mi.scale = Vector3(1.0, 0.15, 1.0)
	outer_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(outer_mi)

	var inner := TorusMesh.new()
	inner.inner_radius = 1.45
	inner.outer_radius = 1.56
	inner.rings = 28
	var inner_mi := MeshInstance3D.new()
	inner_mi.mesh = inner
	inner_mi.material_override = _mats["seal"]
	inner_mi.position = Vector3(0.0, 0.03, 0.0)
	inner_mi.scale = Vector3(1.0, 0.15, 1.0)
	inner_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inner_mi)


func _build_perimeter_and_gates() -> void:
	var pr := Node3D.new()
	pr.name = "PerimeterWalls"
	add_child(pr)

	var wall_len: float = 45.0
	var b: float = 22.0
	# North & South low fortress stone borders + West & East borders
	_add_box_mesh(pr, Vector3(wall_len, 2.2, 1.2), Vector3(0.0, 1.1, -b), _mats["wall"])
	_add_box_mesh(pr, Vector3(wall_len, 1.5, 1.2), Vector3(0.0, 0.75, b), _mats["wall"])
	_add_box_mesh(pr, Vector3(1.2, 2.2, wall_len), Vector3(-b, 1.1, 0.0), _mats["wall"])
	_add_box_mesh(pr, Vector3(1.2, 2.2, wall_len), Vector3(b, 1.1, 0.0), _mats["wall"])

	_add_box_collider(Vector3(wall_len, 4.0, 1.4), Vector3(0.0, 1.5, -b))
	_add_box_collider(Vector3(wall_len, 4.0, 1.4), Vector3(0.0, 1.5, b))
	_add_box_collider(Vector3(1.4, 4.0, wall_len), Vector3(-b, 1.5, 0.0))
	_add_box_collider(Vector3(1.4, 4.0, wall_len), Vector3(b, 1.5, 0.0))

	# North & South Grand 3D Torii Gates
	_build_torii_gate(pr, Vector3(0.0, 0.0, -20.6))
	_build_torii_gate(pr, Vector3(0.0, 0.0, 20.6))


func _build_torii_gate(parent: Node3D, pos: Vector3) -> void:
	_add_shrine_prop(parent, "prop_torii.png", pos, 5.4)


func _build_layout_landmarks(layout: StringName, l_col: Color) -> void:
	var lr := Node3D.new()
	lr.name = "ShrinePillars"
	add_child(lr)

	var lantern_positions: Array[Vector3] = [
		Vector3(-9.5, 0.0, -9.5),
		Vector3(9.5, 0.0, -9.5),
		Vector3(-9.5, 0.0, 9.5),
		Vector3(9.5, 0.0, 9.5),
	]
	if layout == &"pillars" or layout == &"throne":
		lantern_positions.append(Vector3(0.0, 0.0, -14.0))
		lantern_positions.append(Vector3(0.0, 0.0, 14.0))
	elif layout == &"catacomb" or layout == &"graveyard":
		lantern_positions.append(Vector3(-14.0, 0.0, 0.0))
		lantern_positions.append(Vector3(14.0, 0.0, 0.0))

	for i in lantern_positions.size():
		var lp: Vector3 = lantern_positions[i]
		_build_toro_lantern(lr, lp, l_col, i < 6)

	var obelisks: Array[Vector3] = [
		Vector3(-15.5, 0.0, -14.5),
		Vector3(15.5, 0.0, -14.5),
		Vector3(-15.5, 0.0, 14.5),
		Vector3(15.5, 0.0, 14.5),
	]
	for ob in obelisks:
		_add_shrine_prop(lr, "prop_obelisk.png", ob, 2.85)
		_add_box_collider(Vector3(0.9, 2.8, 0.9), ob + Vector3(0.0, 1.4, 0.0))

	var dead_trees: Array[Vector3] = [
		Vector3(-19.2, 0.0, -18.0),
		Vector3(19.2, 0.0, -18.0),
		Vector3(-19.5, 0.0, 0.0),
		Vector3(19.5, 0.0, 0.0),
		Vector3(-19.2, 0.0, 18.0),
		Vector3(19.2, 0.0, 18.0),
	]
	for i in dead_trees.size():
		_add_shrine_prop(lr, "prop_dead_tree.png", dead_trees[i], 4.6, (i % 2) == 1)


func _build_toro_lantern(parent: Node3D, pos: Vector3, l_col: Color, add_light: bool) -> void:
	_add_shrine_prop(parent, "prop_toro_lantern.png", pos, 2.35)
	_add_box_collider(Vector3(0.85, 2.4, 0.85), pos + Vector3(0.0, 1.2, 0.0))

	if add_light:
		var om := OmniLight3D.new()
		om.position = pos + Vector3(0.0, 1.85, 0.45)
		om.light_color = l_col
		om.light_energy = 1.9
		om.omni_range = 10.5
		om.omni_attenuation = 1.15
		om.shadow_enabled = false
		parent.add_child(om)


func _build_spirit_embers(acc_col: Color) -> void:
	var er := Node3D.new()
	er.name = "SpiritEmbers"
	add_child(er)
	var glow_tex := _load_tex("soft_glow.png")
	var rng := RandomNumberGenerator.new()
	rng.seed = 445566

	for _i in 36:
		var sp := Sprite3D.new()
		sp.texture = glow_tex
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.pixel_size = rng.randf_range(0.005, 0.011)
		sp.modulate = Color(acc_col.r, acc_col.g, acc_col.b, 0.58)
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var base := Vector3(rng.randf_range(-19.0, 19.0), rng.randf_range(0.5, 2.8), rng.randf_range(-19.0, 19.0))
		sp.position = base
		er.add_child(sp)
		_embers.append({
			"sprite": sp,
			"base": base,
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.6, 1.4),
		})
