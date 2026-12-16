# Optional CLI helper: godot --headless --path . --script res://tools/make_tileset.gd
extends SceneTree


func _initialize() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(32, 32)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var atlas := TileSetAtlasSource.new()
	atlas.texture = load("res://assets/tiles/shrine_tileset.png") as Texture2D
	atlas.texture_region_size = Vector2i(32, 32)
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

	var err := ResourceSaver.save(ts, "res://assets/tiles/shrine_tileset.tres")
	print("Saved shrine_tileset.tres: ", error_string(err))
	quit(0 if err == OK else 1)
