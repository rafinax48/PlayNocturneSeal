extends Node2D

const TILESET_TEXTURE_PATH := "res://assets/tiles/shrine_tileset.png"
const TILE_SIZE := 32
const MIN_X := -24
const MAX_X := 23
const MIN_Y := -17
const MAX_Y := 16

@onready var ground_layer: TileMapLayer = $GroundLayer
@onready var decor_layer: TileMapLayer = $DecorLayer
@onready var obstacle_layer: TileMapLayer = $ObstacleLayer
@onready var lantern_lights: Node2D = $LanternLights

var _lantern_tex: GradientTexture2D
var _tile_set: TileSet
var _configured: bool = false


func _ready() -> void:
	_ensure_initialized()
	if not _configured:
		configure_stage(GameManager.get_current_stage())


func _ensure_initialized() -> void:
	if _tile_set == null:
		_tile_set = _build_tileset()
		ground_layer.tile_set = _tile_set
		decor_layer.tile_set = _tile_set
		obstacle_layer.tile_set = _tile_set
		ground_layer.collision_enabled = false
		decor_layer.collision_enabled = false
		obstacle_layer.collision_enabled = true
	if _lantern_tex == null:
		_lantern_tex = _create_lantern_texture()


func configure_stage(stage: StageData) -> void:
	_ensure_initialized()
	_configured = true

	ground_layer.clear()
	decor_layer.clear()
	obstacle_layer.clear()
	for child in lantern_lights.get_children():
		child.queue_free()

	var style := stage.layout_style if stage != null else &"shrine"
	var light_col := stage.lantern_light_color if stage != null else Color(1.0, 0.58, 0.34, 1.0)

	if stage != null:
		ground_layer.modulate = stage.ground_tint
		decor_layer.modulate = stage.decor_tint
		obstacle_layer.modulate = stage.obstacle_tint

	_populate_ground(style)
	_populate_decor(style)
	_populate_obstacles(style, light_col)


func get_map_rect() -> Rect2:
	return Rect2(
		float(MIN_X * TILE_SIZE),
		float(MIN_Y * TILE_SIZE),
		float((MAX_X - MIN_X + 1) * TILE_SIZE),
		float((MAX_Y - MIN_Y + 1) * TILE_SIZE)
	)


func get_playable_rect() -> Rect2:
	var inset := float(TILE_SIZE * 2)
	return get_map_rect().grow(-inset)


func _build_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var atlas := TileSetAtlasSource.new()
	atlas.texture = load(TILESET_TEXTURE_PATH) as Texture2D
	atlas.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	ts.add_source(atlas, 0)

	for row in 3:
		for col in 4:
			var coords := Vector2i(col, row)
			atlas.create_tile(coords)
			if row == 2:
				var data := atlas.get_tile_data(coords, 0)
				data.add_collision_polygon(0)
				data.set_collision_polygon_points(0, 0, PackedVector2Array([
					Vector2(-15, -15),
					Vector2(15, -15),
					Vector2(15, 15),
					Vector2(-15, 15),
				]))

	return ts


func _populate_ground(style: StringName) -> void:
	for y in range(MIN_Y, MAX_Y + 1):
		for x in range(MIN_X, MAX_X + 1):
			var h := _cell_hash(x, y)
			var tile_x := 0
			match style:
				&"forest", &"blood_garden":
					if h > 0.92:
						tile_x = 3
					elif h > 0.45:
						tile_x = 2
					elif h > 0.25:
						tile_x = 1
				&"abyssal_hall", &"eclipse_sanctum":
					if h > 0.80:
						tile_x = 3
					elif h > 0.55:
						tile_x = 2
					elif h > 0.35:
						tile_x = 1
				&"cemetery", &"catacombs":
					if h > 0.94:
						tile_x = 3
					elif h > 0.48:
						tile_x = 1
					elif h > 0.30:
						tile_x = 2
				_:
					if h > 0.95:
						tile_x = 3
					elif h > 0.82:
						tile_x = 2
					elif h > 0.64:
						tile_x = 1
			ground_layer.set_cell(Vector2i(x, y), 0, Vector2i(tile_x, 0))


func _populate_decor(style: StringName) -> void:
	for x in range(MIN_X + 1, MAX_X):
		decor_layer.set_cell(Vector2i(x, MIN_Y + 1), 0, Vector2i(1, 1))
		decor_layer.set_cell(Vector2i(x, MAX_Y - 1), 0, Vector2i(1, 1))
	for y in range(MIN_Y + 1, MAX_Y):
		decor_layer.set_cell(Vector2i(MIN_X + 1, y), 0, Vector2i(1, 1))
		decor_layer.set_cell(Vector2i(MAX_X - 1, y), 0, Vector2i(1, 1))

	if style == &"bridge" or style == &"crimson_throne":
		for y in range(-2, 2):
			for x in range(MIN_X + 2, MAX_X - 1):
				decor_layer.set_cell(Vector2i(x, y), 0, Vector2i(2, 1))
	elif style == &"blood_garden" or style == &"eclipse_sanctum":
		for i in range(-14, 14):
			if absi(i) < 15:
				decor_layer.set_cell(Vector2i(i, i), 0, Vector2i(2, 1))
				decor_layer.set_cell(Vector2i(i, -i - 1), 0, Vector2i(2, 1))
	else:
		for x in range(MIN_X + 2, MAX_X - 1):
			decor_layer.set_cell(Vector2i(x, -1), 0, Vector2i(2, 1))
			decor_layer.set_cell(Vector2i(x, 0), 0, Vector2i(2, 1))
		for y in range(MIN_Y + 2, MAX_Y - 1):
			decor_layer.set_cell(Vector2i(-1, y), 0, Vector2i(2, 1))
			decor_layer.set_cell(Vector2i(0, y), 0, Vector2i(2, 1))

	# Central shrine plaza
	for y in range(-4, 4):
		for x in range(-4, 4):
			var is_border := x == -4 or x == 3 or y == -4 or y == 3
			if is_border:
				if x != -1 and x != 0 and y != -1 and y != 0:
					decor_layer.set_cell(Vector2i(x, y), 0, Vector2i(1, 1))
			else:
				decor_layer.set_cell(Vector2i(x, y), 0, Vector2i(0, 1))

	for y in range(-1, 1):
		for x in range(-1, 1):
			decor_layer.set_cell(Vector2i(x, y), 0, Vector2i(3, 1))


func _populate_obstacles(style: StringName, light_col: Color) -> void:
	# Perimeter walls
	for x in range(MIN_X, MAX_X + 1):
		var use_fence := absi(x) >= 4 and absi(x) <= 10
		var wall_tile := Vector2i(3, 2) if use_fence else Vector2i(0, 2)
		obstacle_layer.set_cell(Vector2i(x, MIN_Y), 0, wall_tile)
		obstacle_layer.set_cell(Vector2i(x, MAX_Y), 0, wall_tile)

	for y in range(MIN_Y + 1, MAX_Y):
		var use_fence := absi(y) >= 3 and absi(y) <= 7
		var wall_tile := Vector2i(3, 2) if use_fence else Vector2i(0, 2)
		obstacle_layer.set_cell(Vector2i(MIN_X, y), 0, wall_tile)
		obstacle_layer.set_cell(Vector2i(MAX_X, y), 0, wall_tile)

	var pillars: Array[Vector2i] = []
	var walls: Array[Vector2i] = []
	var fences: Array[Vector2i] = []
	var lanterns: Array[Vector2i] = []

	match style:
		&"forest":
			pillars = [Vector2i(-12, -9), Vector2i(11, -9), Vector2i(-12, 8), Vector2i(11, 8)]
			fences = [
				Vector2i(-7, -5), Vector2i(-6, -5), Vector2i(5, -5), Vector2i(6, -5),
				Vector2i(-7, 4), Vector2i(-6, 4), Vector2i(5, 4), Vector2i(6, 4),
			]
			lanterns = [
				Vector2i(-4, -4), Vector2i(3, -4), Vector2i(-4, 3), Vector2i(3, 3),
				Vector2i(-15, -3), Vector2i(14, -3), Vector2i(-15, 2), Vector2i(14, 2),
			]
		&"cemetery":
			for gx in [-14, -9, 8, 13]:
				for gy in [-10, -5, 4, 9]:
					walls.append(Vector2i(gx, gy))
			fences = [Vector2i(-15, -10), Vector2i(14, -10), Vector2i(-15, 9), Vector2i(14, 9)]
			lanterns = [Vector2i(-5, -4), Vector2i(4, -4), Vector2i(-5, 3), Vector2i(4, 3), Vector2i(0, -11), Vector2i(0, 10)]
		&"catacombs":
			for bx in [-10, 9]:
				for by in [-7, 6]:
					walls.append(Vector2i(bx, by))
					walls.append(Vector2i(bx + 1, by))
					walls.append(Vector2i(bx, by + 1))
			lanterns = [
				Vector2i(-5, -5), Vector2i(4, -5), Vector2i(-5, 4), Vector2i(4, 4),
				Vector2i(-17, -7), Vector2i(16, -7), Vector2i(-17, 6), Vector2i(16, 6),
			]
		&"bridge":
			for bx in range(-18, 18, 6):
				if absi(bx) >= 3:
					pillars.append(Vector2i(bx, -5))
					pillars.append(Vector2i(bx, 4))
					fences.append(Vector2i(bx + 2, -5))
					fences.append(Vector2i(bx + 2, 4))
			lanterns = [
				Vector2i(-12, -4), Vector2i(11, -4), Vector2i(-12, 3), Vector2i(11, 3),
				Vector2i(-4, -4), Vector2i(3, -4), Vector2i(-4, 3), Vector2i(3, 3),
			]
		&"belltower":
			for i in range(-8, 9):
				if absi(i) > 2:
					walls.append(Vector2i(i, -9))
					walls.append(Vector2i(i, 8))
			for j in range(-8, 8):
				if absi(j) > 2:
					walls.append(Vector2i(-11, j))
					walls.append(Vector2i(10, j))
			pillars = [Vector2i(-5, -5), Vector2i(4, -5), Vector2i(-5, 4), Vector2i(4, 4)]
			lanterns = [Vector2i(-3, -3), Vector2i(2, -3), Vector2i(-3, 2), Vector2i(2, 2), Vector2i(-16, 0), Vector2i(15, 0)]
		&"blood_garden":
			fences = [
				Vector2i(-10, -7), Vector2i(-9, -7), Vector2i(8, -7), Vector2i(9, -7),
				Vector2i(-10, 6), Vector2i(-9, 6), Vector2i(8, 6), Vector2i(9, 6),
			]
			pillars = [Vector2i(-6, -9), Vector2i(5, -9), Vector2i(-6, 8), Vector2i(5, 8)]
			lanterns = [
				Vector2i(-4, -4), Vector2i(3, -4), Vector2i(-4, 3), Vector2i(3, 3),
				Vector2i(-14, -6), Vector2i(13, -6), Vector2i(-14, 5), Vector2i(13, 5),
			]
		&"abyssal_hall":
			for px in [-14, -7, 6, 13]:
				pillars.append(Vector2i(px, -6))
				pillars.append(Vector2i(px, 5))
			lanterns = [
				Vector2i(-10, -6), Vector2i(9, -6), Vector2i(-10, 5), Vector2i(9, 5),
				Vector2i(-4, -3), Vector2i(3, -3), Vector2i(-4, 2), Vector2i(3, 2),
			]
		&"eclipse_sanctum":
			pillars = [
				Vector2i(-9, -7), Vector2i(8, -7), Vector2i(-9, 6), Vector2i(8, 6),
				Vector2i(-15, -3), Vector2i(14, -3), Vector2i(-15, 2), Vector2i(14, 2),
			]
			walls = [Vector2i(-6, -4), Vector2i(5, -4), Vector2i(-6, 3), Vector2i(5, 3)]
			lanterns = [Vector2i(-4, -4), Vector2i(3, -4), Vector2i(-4, 3), Vector2i(3, 3), Vector2i(-12, -9), Vector2i(11, -9)]
		&"crimson_throne":
			for px in [-16, -10, -5, 4, 9, 15]:
				pillars.append(Vector2i(px, -5))
				pillars.append(Vector2i(px, 4))
			walls = [Vector2i(18, -3), Vector2i(18, -2), Vector2i(18, 1), Vector2i(18, 2)]
			lanterns = [
				Vector2i(-13, -4), Vector2i(-7, -4), Vector2i(6, -4), Vector2i(12, -4),
				Vector2i(-13, 3), Vector2i(-7, 3), Vector2i(6, 3), Vector2i(12, 3),
			]
		_:
			pillars = [Vector2i(-8, -6), Vector2i(7, -6), Vector2i(-8, 5), Vector2i(7, 5)]
			lanterns = [
				Vector2i(-4, -4), Vector2i(3, -4), Vector2i(-4, 3), Vector2i(3, 3),
				Vector2i(-14, -4), Vector2i(13, -4), Vector2i(-14, 3), Vector2i(13, 3),
			]

	for cell in walls:
		if _is_spawn_safe(cell):
			obstacle_layer.set_cell(cell, 0, Vector2i(0, 2))
	for cell in fences:
		if _is_spawn_safe(cell):
			obstacle_layer.set_cell(cell, 0, Vector2i(3, 2))
	for cell in pillars:
		if _is_spawn_safe(cell):
			obstacle_layer.set_cell(cell, 0, Vector2i(1, 2))
	for cell in lanterns:
		if _is_spawn_safe(cell):
			obstacle_layer.set_cell(cell, 0, Vector2i(2, 2))
			_spawn_lantern_light(obstacle_layer.map_to_local(cell), light_col)


func _is_spawn_safe(cell: Vector2i) -> bool:
	return absi(cell.x) > 2 or absi(cell.y) > 2


func _spawn_lantern_light(local_pos: Vector2, col: Color) -> void:
	var light := PointLight2D.new()
	light.position = local_pos
	light.texture = _lantern_tex
	light.texture_scale = 2.1
	light.color = col
	light.energy = 1.05
	lantern_lights.add_child(light)


func _create_lantern_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.94, 0.85, 1.0),
		Color(0.95, 0.72, 0.6, 0.45),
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


func _cell_hash(x: int, y: int) -> float:
	var n := float((x * 374761393 + y * 668265263) & 0x7fffffff)
	return absf(fmod(sin(n * 0.0001) * 43758.5453, 1.0))
