extends Node2D

@onready var sprite: AnimatedSprite2D = $Sprite

var aim_direction: Vector2 = Vector2.RIGHT
var move_velocity: Vector2 = Vector2.ZERO
var is_dashing: bool = false

var _seal_angle: float = 0.0
var _flash_amount: float = 0.0
var _afterimages: Array[Dictionary] = []
var _facing: StringName = &"down"
var _is_4dir: bool = false


func _ready() -> void:
	_setup_sprite_frames()


func _setup_sprite_frames() -> void:
	if sprite == null:
		return
	var sheet_path := PlayerProgress.get_selected_mc_sheet_path()
	var tex := load(sheet_path) as Texture2D
	if tex == null or tex.get_width() < 256:
		var img := Image.load_from_file(ProjectSettings.globalize_path(sheet_path))
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	if tex == null:
		return

	var fw: int = maxi(1, tex.get_width() / 4)
	_is_4dir = tex.get_height() >= fw * 6
	var fh: int = fw if _is_4dir else maxi(1, tex.get_height() / 2)

	var frames := SpriteFrames.new()
	if _is_4dir:
		var row_specs := [
			[&"idle_down", 0, 5.5],
			[&"walk_down", 1, 9.0],
			[&"idle_up", 2, 5.5],
			[&"walk_up", 3, 9.0],
			[&"idle_right", 4, 5.5],
			[&"walk_right", 5, 9.5],
		]
		for spec in row_specs:
			var anim_name: StringName = spec[0]
			var row_idx: int = spec[1]
			var fps: float = spec[2]
			frames.add_animation(anim_name)
			frames.set_animation_speed(anim_name, fps)
			frames.set_animation_loop(anim_name, true)
			for col in 4:
				var at := AtlasTexture.new()
				at.atlas = tex
				at.region = Rect2(col * fw, row_idx * fh, fw, fh)
				frames.add_frame(anim_name, at)
	else:
		frames.add_animation(&"idle")
		frames.set_animation_speed(&"idle", 6.0)
		frames.set_animation_loop(&"idle", true)
		frames.add_animation(&"walk")
		frames.set_animation_speed(&"walk", 10.0)
		frames.set_animation_loop(&"walk", true)
		for col in 4:
			var idle_atlas := AtlasTexture.new()
			idle_atlas.atlas = tex
			idle_atlas.region = Rect2(col * fw, 0, fw, fh)
			frames.add_frame(&"idle", idle_atlas)
			var walk_atlas := AtlasTexture.new()
			walk_atlas.atlas = tex
			walk_atlas.region = Rect2(col * fw, fh, fw, fh)
			frames.add_frame(&"walk", walk_atlas)

	sprite.sprite_frames = frames
	sprite.play(&"idle_down" if _is_4dir else &"idle")


func _process(delta: float) -> void:
	_seal_angle += delta * (2.6 if is_dashing else 0.7)

	if _flash_amount > 0.0:
		_flash_amount = maxf(0.0, _flash_amount - delta * 6.5)
		if sprite != null and sprite.material is ShaderMaterial:
			(sprite.material as ShaderMaterial).set_shader_parameter(&"flash_amount", _flash_amount)

	for i in range(_afterimages.size() - 1, -1, -1):
		var ghost: Dictionary = _afterimages[i]
		ghost["alpha"] = float(ghost["alpha"]) - delta * 3.8
		if float(ghost["alpha"]) <= 0.0:
			_afterimages.remove_at(i)

	if sprite != null and sprite.sprite_frames != null:
		var is_moving := move_velocity.length_squared() > 25.0
		if is_moving:
			if absf(move_velocity.x) > absf(move_velocity.y) + 0.01:
				_facing = &"right" if move_velocity.x > 0.0 else &"left"
			elif absf(move_velocity.y) > absf(move_velocity.x) + 0.01:
				_facing = &"down" if move_velocity.y > 0.0 else &"up"
		if _is_4dir:
			var prefix := "walk_" if is_moving else "idle_"
			var desired := StringName(prefix + ("right" if (_facing == &"left" or _facing == &"right") else String(_facing)))
			sprite.flip_h = _facing == &"left"
			if sprite.animation != desired:
				sprite.play(desired)
		else:
			var desired := &"walk" if is_moving else &"idle"
			if sprite.animation != desired:
				sprite.play(desired)
			sprite.flip_h = aim_direction.x < 0.0

	queue_redraw()


func trigger_hit_flash() -> void:
	_flash_amount = 1.0
	if sprite != null and sprite.material is ShaderMaterial:
		(sprite.material as ShaderMaterial).set_shader_parameter(&"flash_amount", 1.0)


func spawn_afterimage(world_pos: Vector2) -> void:
	_afterimages.append({
		"world_pos": world_pos,
		"alpha": 0.55,
	})


func _draw() -> void:
	# Dash afterimages in world space
	for ghost in _afterimages:
		var offset: Vector2 = (ghost["world_pos"] as Vector2) - global_position
		var a: float = float(ghost["alpha"])
		draw_circle(offset + Vector2(0, -10), 11.0, Color(0.55, 0.22, 0.85, a))
		var cloak_pts := PackedVector2Array([
			offset + Vector2(-9, -6),
			offset + Vector2(9, -6),
			offset + Vector2(13, 12),
			offset + Vector2(-13, 12),
		])
		draw_colored_polygon(cloak_pts, Color(0.32, 0.14, 0.55, a * 0.8))

	# Subtle rotating occult seal ring at feet
	var ring_col := Color(0.66, 0.26, 0.92, 0.42)
	draw_arc(Vector2(0, 11), 19.0, 0.0, TAU, 28, ring_col, 1.5)
	for i in 4:
		var ang := _seal_angle + i * (TAU / 4.0)
		var p1 := Vector2(0, 11) + Vector2.from_angle(ang) * 16.0
		var p2 := Vector2(0, 11) + Vector2.from_angle(ang) * 22.0
		draw_line(p1, p2, Color(0.92, 0.32, 0.46, 0.65), 1.5)

	# Ground shadow beneath sprite
	draw_circle(Vector2(0, 11), 11.0, Color(0.02, 0.01, 0.05, 0.55))
