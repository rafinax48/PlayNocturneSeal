extends Node2D

const TILESET_PATH := "res://assets/tiles/kingdom_tileset.png"
const TILESET_NORMAL_PATH := "res://assets/tiles/kingdom_tileset_normal.png"
const ATLAS_TILE_SIZE := 64
const WORLD_TILE_SIZE := 32
const LAYER_SCALE := Vector2(0.5, 0.5)
const MIN_X := -30
const MAX_X := 29
const MIN_Y := -22
const MAX_Y := 21

@onready var ground_layer: TileMapLayer = $GroundLayer
@onready var decor_layer: TileMapLayer = $DecorLayer
@onready var obstacle_layer: TileMapLayer = $ObstacleLayer
@onready var lights_parent: Node2D = $Lights

var _light_tex: GradientTexture2D
var _fireflies: Array[Dictionary] = []
var _building_entrances: Array[Dictionary] = []
var _pennant_spans: Array[Array] = []
var _time: float = 0.0


func _ready() -> void:
	var ts := _build_tileset()
	ground_layer.tile_set = ts
	decor_layer.tile_set = ts
	obstacle_layer.tile_set = ts

	ground_layer.scale = LAYER_SCALE
	decor_layer.scale = LAYER_SCALE
	obstacle_layer.scale = LAYER_SCALE
	ground_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	decor_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	obstacle_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

	ground_layer.collision_enabled = false
	decor_layer.collision_enabled = false
	obstacle_layer.collision_enabled = true

	_light_tex = _create_radial_texture()
	_populate_kingdom()
	_init_pennants()
	_init_fireflies()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	# Overhead festive bunting pennants strung across avenues (inspired by Octopath night towns)
	var flag_cols: Array[Color] = [
		Color(0.84, 0.22, 0.30, 0.90),
		Color(0.92, 0.72, 0.28, 0.90),
		Color(0.28, 0.56, 0.72, 0.90),
		Color(0.64, 0.34, 0.76, 0.90),
	]
	for span in _pennant_spans:
		var p0: Vector2 = span[0]
		var p1: Vector2 = span[1]
		var segs := 10
		var prev := p0
		for i in range(1, segs + 1):
			var t := float(i) / float(segs)
			var sag := sin(t * PI) * 10.0 + sin(_time * 1.4 + float(i)) * 0.8
			var pt := p0.lerp(p1, t) + Vector2(0.0, sag)
			draw_line(prev, pt, Color(0.14, 0.12, 0.18, 0.75), 1.4)
			if i < segs:
				var fcol := flag_cols[i % flag_cols.size()]
				var tip := pt + Vector2(0.0, 7.0)
				var side := (pt - prev).normalized() * 3.2
				draw_colored_polygon(PackedVector2Array([pt - side, pt + side, tip]), fcol)
			prev = pt

	# Warm drifting golden dust motes & night fireflies
	for f in _fireflies:
		var base_pos: Vector2 = f["pos"]
		var phase: float = float(f["phase"])
		var pos := base_pos + Vector2(sin(_time * 0.85 + phase) * 14.0, cos(_time * 1.05 + phase) * 10.0)
		var alpha := 0.26 + 0.38 * (0.5 + 0.5 * sin(_time * 2.2 + phase))
		draw_circle(pos, 4.2, Color(1.0, 0.84, 0.44, alpha * 0.28))
		draw_circle(pos, 1.6, Color(1.0, 0.94, 0.64, alpha))


func get_map_rect() -> Rect2:
	return Rect2(
		float(MIN_X * WORLD_TILE_SIZE),
		float(MIN_Y * WORLD_TILE_SIZE),
		float((MAX_X - MIN_X + 1) * WORLD_TILE_SIZE),
		float((MAX_Y - MIN_Y + 1) * WORLD_TILE_SIZE)
	)


func get_building_entrances() -> Array[Dictionary]:
	return _building_entrances


func _cell_to_world(cell: Vector2i) -> Vector2:
	return obstacle_layer.map_to_local(cell) * 0.5


func _load_texture_safe(res_path: String, min_width: int) -> Texture2D:
	var tex := load(res_path) as Texture2D
	if tex != null and tex.get_width() >= min_width:
		return tex
	var img := Image.load_from_file(ProjectSettings.globalize_path(res_path))
	if img != null and not img.is_empty():
		return ImageTexture.create_from_image(img)
	return tex


func _build_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(ATLAS_TILE_SIZE, ATLAS_TILE_SIZE)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var diff_tex := _load_texture_safe(TILESET_PATH, 512)
	var norm_tex := _load_texture_safe(TILESET_NORMAL_PATH, 512)

	var canvas_tex := CanvasTexture.new()
	canvas_tex.diffuse_texture = diff_tex
	if norm_tex != null:
		canvas_tex.normal_texture = norm_tex
	canvas_tex.specular_color = Color(0.95, 0.86, 0.72, 1.0)
	canvas_tex.specular_shininess = 0.42
	canvas_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

	var atlas := TileSetAtlasSource.new()
	atlas.texture = canvas_tex
	atlas.texture_region_size = Vector2i(ATLAS_TILE_SIZE, ATLAS_TILE_SIZE)
	ts.add_source(atlas, 0)

	for row in 5:
		for col in 8:
			var coords := Vector2i(col, row)
			atlas.create_tile(coords)
			var is_solid := (row in [1, 2, 3]) or (row == 4 and col != 4)
			if is_solid:
				var data := atlas.get_tile_data(coords, 0)
				if data != null:
					data.add_collision_polygon(0)
					data.set_collision_polygon_points(0, 0, PackedVector2Array([
						Vector2(-30, -30),
						Vector2(30, -30),
						Vector2(30, 30),
						Vector2(-30, 30),
					]))

	return ts


func _populate_kingdom() -> void:
	_paint_ground_and_roads()
	_paint_decor_and_carpets()
	_paint_castle_north_wall()
	_paint_central_plaza_props()
	_paint_all_buildings()
	_paint_street_dressing()


func _paint_ground_and_roads() -> void:
	for y in range(MIN_Y, MAX_Y + 1):
		for x in range(MIN_X, MAX_X + 1):
			var cell := Vector2i(x, y)
			var on_ns_main := x >= -2 and x <= 1 and y >= -16 and y <= 20
			var on_ew_main := y >= -2 and y <= 1 and x >= -28 and x <= 27
			var on_north_cross := y >= -5 and y <= -3 and x >= -27 and x <= 27
			var on_south_blvd := (y >= 10 and y <= 13 or y == 20) and x >= -27 and x <= 27
			var on_west_ave := x >= -17 and x <= -15 and y >= -14 and y <= 20
			var on_east_ave := x >= 15 and x <= 17 and y >= -14 and y <= 20

			if absi(x) <= 5 and absi(y) <= 5 and x >= -5 and x <= 4 and y >= -5 and y <= 4:
				ground_layer.set_cell(cell, 0, Vector2i(2, 0))  # Royal Plaza flagstone
			elif on_ns_main or on_ew_main or on_north_cross or on_south_blvd or on_west_ave or on_east_ave:
				ground_layer.set_cell(cell, 0, Vector2i(1, 0))  # Moonlit main road stone
			elif (x <= -27 or x >= 27) and y >= -14:
				ground_layer.set_cell(cell, 0, Vector2i(6, 0))  # Side garden grass
			else:
				ground_layer.set_cell(cell, 0, Vector2i(0, 0))  # Cobblestone alleys


func _paint_decor_and_carpets() -> void:
	# Plaza stone curb border
	for x in range(-5, 5):
		if x < -2 or x > 1:
			decor_layer.set_cell(Vector2i(x, -5), 0, Vector2i(7, 0))
			decor_layer.set_cell(Vector2i(x, 4), 0, Vector2i(7, 0))
	for y in range(-5, 5):
		if y < -2 or y > 1:
			decor_layer.set_cell(Vector2i(-5, y), 0, Vector2i(7, 0))
			decor_layer.set_cell(Vector2i(4, y), 0, Vector2i(7, 0))

	# Seamless vertical royal crimson carpet (North Gate -> Fountain -> South)
	for y in range(-15, 19):
		if y >= -1 and y <= 0:
			continue
		decor_layer.set_cell(Vector2i(-1, y), 0, Vector2i(3, 0))
		decor_layer.set_cell(Vector2i(0, y), 0, Vector2i(3, 0))

	# Seamless horizontal royal crimson carpet
	for x in range(-16, 16):
		if x >= -1 and x <= 0:
			continue
		decor_layer.set_cell(Vector2i(x, -1), 0, Vector2i(4, 0))
		decor_layer.set_cell(Vector2i(x, 0), 0, Vector2i(4, 0))

	# Glowing Dungeon Warp Portal floor at North Gate
	var portal_coords: Array[int] = [-1, 0]
	var portal_rows: Array[int] = [-16, -15]
	for px in portal_coords:
		for py in portal_rows:
			decor_layer.set_cell(Vector2i(px, py), 0, Vector2i(4, 4))
	_spawn_light(Vector2(0, -480), Color(0.84, 0.36, 1.0, 1.0), 3.1, 1.45)


func _paint_castle_north_wall() -> void:
	for x in range(MIN_X, MAX_X + 1):
		obstacle_layer.set_cell(Vector2i(x, MIN_Y), 0, Vector2i(5, 1))
		obstacle_layer.set_cell(Vector2i(x, MAX_Y), 0, Vector2i(5, 1))
	for y in range(MIN_Y, MAX_Y + 1):
		obstacle_layer.set_cell(Vector2i(MIN_X, y), 0, Vector2i(6, 1))
		obstacle_layer.set_cell(Vector2i(MAX_X, y), 0, Vector2i(6, 1))

	for y in range(-21, -16):
		for x in range(MIN_X + 1, MAX_X):
			if x >= -2 and x <= 1 and y >= -18:
				continue
			if y == -21:
				obstacle_layer.set_cell(Vector2i(x, y), 0, Vector2i(5, 1))
			elif y == -17 and (absi(x) == 4 or absi(x) == 10 or absi(x) == 18):
				obstacle_layer.set_cell(Vector2i(x, y), 0, Vector2i(7, 1))
			elif y == -18 and absi(x) % 4 == 2:
				obstacle_layer.set_cell(Vector2i(x, y), 0, Vector2i(6, 1))
			else:
				obstacle_layer.set_cell(Vector2i(x, y), 0, Vector2i(2, 2))

	var tower_cols: Array[int] = [-5, -4, -3, 2, 3, 4]
	for tx in tower_cols:
		obstacle_layer.set_cell(Vector2i(tx, -16), 0, Vector2i(6, 1))
		obstacle_layer.set_cell(Vector2i(tx, -15), 0, Vector2i(7, 1) if absi(tx) == 3 or tx == 2 else Vector2i(2, 2))

	_spawn_light(Vector2(-112, -480), Color(1.0, 0.72, 0.36, 1.0), 2.3, 1.05)
	_spawn_light(Vector2(112, -480), Color(1.0, 0.72, 0.36, 1.0), 2.3, 1.05)


func _paint_central_plaza_props() -> void:
	obstacle_layer.set_cell(Vector2i(-1, -1), 0, Vector2i(0, 4))
	obstacle_layer.set_cell(Vector2i(0, -1), 0, Vector2i(1, 4))
	obstacle_layer.set_cell(Vector2i(-1, 0), 0, Vector2i(2, 4))
	obstacle_layer.set_cell(Vector2i(0, 0), 0, Vector2i(3, 4))
	_spawn_light(Vector2(0, 0), Color(0.55, 0.84, 1.0, 1.0), 2.5, 0.85)

	var benches: Array[Vector2i] = [Vector2i(-4, -2), Vector2i(3, -2), Vector2i(-4, 1), Vector2i(3, 1)]
	for cell in benches:
		obstacle_layer.set_cell(cell, 0, Vector2i(4, 3))

	var planters: Array[Vector2i] = [Vector2i(-4, -4), Vector2i(3, -4), Vector2i(-4, 3), Vector2i(3, 3)]
	for cell in planters:
		obstacle_layer.set_cell(cell, 0, Vector2i(2, 3))

	var plaza_lamps: Array[Vector2i] = [Vector2i(-5, -5), Vector2i(4, -5), Vector2i(-5, 4), Vector2i(4, 4)]
	for cell in plaza_lamps:
		_place_lamp(cell)


func _paint_all_buildings() -> void:
	_building_entrances.clear()

	# 1. Blacksmith Forge (Toko Enhance) - West-North Plaza
	_build_medieval_house(-14, -11, 7, 5, Vector2i(3, 1), Vector2i(7, 2), 3, true)
	_register_entrance(&"blacksmith", "Blacksmith Forge", "Toko Enhance", Color(1.0, 0.65, 0.34, 1.0), -11, -7, -11, -6)
	obstacle_layer.set_cell(Vector2i(-13, -6), 0, Vector2i(6, 4))
	obstacle_layer.set_cell(Vector2i(-9, -6), 0, Vector2i(3, 3))

	# 2. Adventurer's Guild Hall (Guild & Misi) - East-North Plaza
	_build_medieval_house(7, -12, 8, 6, Vector2i(0, 1), Vector2i(6, 2), 4, false)
	_register_entrance(&"guild_hall", "Adventurer's Guild", "Guild & Misi", Color(0.84, 0.52, 1.0, 1.0), 11, -7, 11, -6)
	obstacle_layer.set_cell(Vector2i(8, -6), 0, Vector2i(5, 4))
	obstacle_layer.set_cell(Vector2i(13, -6), 0, Vector2i(7, 3))

	# 3. Royal Armory (Toko Senjata) - West-South Plaza
	_build_medieval_house(-14, 4, 7, 5, Vector2i(1, 1), Vector2i(4, 2), 3, false)
	_register_entrance(&"armory", "Royal Armory", "Toko Senjata", Color(0.98, 0.82, 0.38, 1.0), -11, 8, -11, 9)
	obstacle_layer.set_cell(Vector2i(-13, 9), 0, Vector2i(5, 3))
	obstacle_layer.set_cell(Vector2i(-9, 9), 0, Vector2i(5, 3))

	# 4. Alchemist Apothecary (Toko Ramuan) - East-South Plaza
	_build_medieval_house(7, 4, 7, 5, Vector2i(2, 1), Vector2i(5, 2), 3, false)
	_register_entrance(&"apothecary", "Apothecary", "Toko Ramuan", Color(0.42, 0.94, 0.78, 1.0), 10, 8, 10, 9)
	obstacle_layer.set_cell(Vector2i(8, 9), 0, Vector2i(6, 3))
	obstacle_layer.set_cell(Vector2i(12, 9), 0, Vector2i(2, 3))

	# 5. Royal Library / Arcanist Hall - Far North-West
	_build_medieval_house(-26, -12, 7, 5, Vector2i(0, 1), Vector2i(6, 2), 3, false)
	_register_entrance(&"library", "Royal Library", "Arsip Kerajaan", Color(0.72, 0.76, 1.0, 1.0), -23, -8, -23, -7)

	# 6. Noble Manor House - Far North-East
	_build_medieval_house(19, -12, 7, 5, Vector2i(2, 1), Vector2i(5, 2), 3, false)
	_register_entrance(&"noble_manor", "Noble Manor", "Kediaman Bangsawan", Color(0.98, 0.84, 0.42, 1.0), 22, -8, 22, -7)

	# 7. The Moonlit Tankard Tavern - Far South-West
	_build_medieval_house(-26, 4, 7, 5, Vector2i(1, 1), Vector2i(4, 2), 3, false)
	_register_entrance(&"tavern", "Moonlit Tankard", "Tavern & Inn", Color(0.98, 0.74, 0.44, 1.0), -23, 8, -23, 9)
	obstacle_layer.set_cell(Vector2i(-25, 9), 0, Vector2i(3, 3))
	obstacle_layer.set_cell(Vector2i(-20, 9), 0, Vector2i(7, 3))

	# 8. Night Market Hall & Stalls - Far South-East
	_build_medieval_house(19, 4, 7, 5, Vector2i(0, 1), Vector2i(4, 2), 3, false)
	_register_entrance(&"market_hall", "Night Market Hall", "Aula Pasar Malam", Color(0.68, 0.92, 0.56, 1.0), 22, 8, 22, 9)
	obstacle_layer.set_cell(Vector2i(20, 9), 0, Vector2i(7, 4))
	obstacle_layer.set_cell(Vector2i(23, 9), 0, Vector2i(7, 4))
	obstacle_layer.set_cell(Vector2i(25, 9), 0, Vector2i(3, 3))

	# 9-12. Southern Boulevard Townhouses
	_build_medieval_house(-14, 15, 7, 5, Vector2i(3, 1), Vector2i(4, 2), 3, false)
	_register_entrance(&"house_sw", "Rumah Mira", "Pengrajin Selatan", Color(0.94, 0.78, 0.86, 1.0), -11, 19, -11, 20)

	_build_medieval_house(7, 15, 7, 5, Vector2i(1, 1), Vector2i(5, 2), 3, false)
	_register_entrance(&"house_se", "Rumah Sir Rowan", "Ksatria Pensiun", Color(0.76, 0.86, 0.98, 1.0), 10, 19, 10, 20)

	_build_medieval_house(-26, 15, 7, 5, Vector2i(2, 1), Vector2i(6, 2), 3, false)
	_register_entrance(&"cottage_sw", "Pondok Botani", "Tanaman Malam", Color(0.56, 0.95, 0.74, 1.0), -23, 19, -23, 20)

	_build_medieval_house(19, 15, 7, 5, Vector2i(0, 1), Vector2i(4, 2), 3, false)
	_register_entrance(&"cottage_se", "Toko Roti Ottilie", "Roti Malam", Color(0.98, 0.82, 0.52, 1.0), 22, 19, 22, 20)


func _register_entrance(
	id: StringName,
	b_name: String,
	b_role: String,
	accent: Color,
	door_x: int,
	door_y: int,
	ret_x: int,
	ret_y: int
) -> void:
	_building_entrances.append({
		"id": id,
		"name": b_name,
		"role": b_role,
		"accent": accent,
		"door_pos": _cell_to_world(Vector2i(door_x, door_y)) + Vector2(0, 14),
		"return_pos": _cell_to_world(Vector2i(ret_x, ret_y)) + Vector2(0, 6),
	})


func _build_medieval_house(
	x0: int,
	y0: int,
	w: int,
	h: int,
	roof_tile: Vector2i,
	awning_tile: Vector2i,
	door_offset_x: int,
	has_furnace: bool
) -> void:
	var roof_rows := h - 2
	for dy in h:
		var y := y0 + dy
		for dx in w:
			var x := x0 + dx
			var cell := Vector2i(x, y)
			if dy < roof_rows:
				if dy == 0 and dx > 0 and dx < w - 1:
					obstacle_layer.set_cell(cell, 0, Vector2i(4, 1))  # Attic dormer gable
				else:
					obstacle_layer.set_cell(cell, 0, roof_tile)
			elif dy == roof_rows:
				var is_window := (dx % 2 == 1) and dx > 0 and dx < w - 1
				obstacle_layer.set_cell(cell, 0, Vector2i(1, 2) if is_window else Vector2i(0, 2))
			else:
				if dx == door_offset_x:
					obstacle_layer.set_cell(cell, 0, Vector2i(3, 2))
				elif has_furnace and absi(dx - door_offset_x) == 1:
					obstacle_layer.set_cell(cell, 0, Vector2i(7, 2))
				elif dx > 0 and dx < w - 1:
					obstacle_layer.set_cell(cell, 0, awning_tile)
				else:
					obstacle_layer.set_cell(cell, 0, Vector2i(2, 2))

	# Raised stone sidewalk strip directly in front of each storefront
	for dx in range(-1, w + 1):
		var curb := Vector2i(x0 + dx, y0 + h)
		if decor_layer.get_cell_source_id(curb) == -1:
			decor_layer.set_cell(curb, 0, Vector2i(7, 0))

	var door_world := _cell_to_world(Vector2i(x0 + door_offset_x, y0 + h))
	_spawn_light(door_world, Color(1.0, 0.78, 0.44, 1.0), 2.5, 1.1)


func _paint_street_dressing() -> void:
	var lamps: Array[Vector2i] = [
		Vector2i(-15, -6), Vector2i(15, -6),
		Vector2i(-15, 3), Vector2i(15, 3),
		Vector2i(-15, 14), Vector2i(15, 14),
		Vector2i(-3, -10), Vector2i(2, -10),
		Vector2i(-3, 9), Vector2i(2, 9),
		Vector2i(-3, 14), Vector2i(2, 14),
		Vector2i(-20, -6), Vector2i(20, -6),
		Vector2i(-20, 14), Vector2i(20, 14),
	]
	for cell in lamps:
		_place_lamp(cell)

	var trees: Array[Vector2i] = [
		Vector2i(-28, -13), Vector2i(-28, -5), Vector2i(-28, 3), Vector2i(-28, 12),
		Vector2i(27, -13), Vector2i(27, -5), Vector2i(27, 3), Vector2i(27, 12),
		Vector2i(-18, -13), Vector2i(18, -13),
		Vector2i(-18, 2), Vector2i(18, 2),
		Vector2i(-6, -13), Vector2i(5, -13),
		Vector2i(-6, 15), Vector2i(5, 15),
	]
	for cell in trees:
		obstacle_layer.set_cell(cell, 0, Vector2i(1, 3))

	var barrels: Array[Vector2i] = [Vector2i(-7, -11), Vector2i(6, -11), Vector2i(-18, 8), Vector2i(18, 8)]
	for cell in barrels:
		obstacle_layer.set_cell(cell, 0, Vector2i(3, 3))

	var extra_planters: Array[Vector2i] = [Vector2i(-7, 4), Vector2i(6, 4), Vector2i(-22, 14), Vector2i(22, 14)]
	for cell in extra_planters:
		obstacle_layer.set_cell(cell, 0, Vector2i(2, 3))

	var benches: Array[Vector2i] = [Vector2i(-18, -6), Vector2i(18, -6)]
	for cell in benches:
		obstacle_layer.set_cell(cell, 0, Vector2i(4, 3))


func _place_lamp(cell: Vector2i) -> void:
	obstacle_layer.set_cell(cell, 0, Vector2i(0, 3))
	_spawn_light(_cell_to_world(cell), Color(1.0, 0.74, 0.38, 1.0), 2.7, 1.2)


func _spawn_light(pos: Vector2, col: Color, tex_scale: float, energy: float) -> void:
	var light := PointLight2D.new()
	light.position = pos
	light.texture = _light_tex
	light.texture_scale = tex_scale
	light.color = col
	light.energy = energy
	light.height = 44.0
	lights_parent.add_child(light)


func _create_radial_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.95, 0.86, 1.0),
		Color(0.95, 0.76, 0.52, 0.48),
		Color(0.0, 0.0, 0.0, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.width = 192
	tex.height = 192
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.gradient = grad
	return tex


func _init_pennants() -> void:
	_pennant_spans = [
		[_cell_to_world(Vector2i(-15, -7)), _cell_to_world(Vector2i(-7, -7))],
		[_cell_to_world(Vector2i(-3, -11)), _cell_to_world(Vector2i(2, -11))],
		[_cell_to_world(Vector2i(6, -7)), _cell_to_world(Vector2i(15, -7))],
		[_cell_to_world(Vector2i(-15, 3)), _cell_to_world(Vector2i(-7, 3))],
		[_cell_to_world(Vector2i(6, 3)), _cell_to_world(Vector2i(15, 3))],
	]


func _init_fireflies() -> void:
	var bounds := get_map_rect().grow(-96.0)
	for _i in 48:
		_fireflies.append({
			"pos": Vector2(
				randf_range(bounds.position.x, bounds.end.x),
				randf_range(bounds.position.y, bounds.end.y)
			),
			"phase": randf() * TAU,
		})
