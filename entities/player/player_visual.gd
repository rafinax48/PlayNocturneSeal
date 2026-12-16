extends Node2D

const KUROHA_SHEET_PATH := "res://assets/sprites/characters/kuroha_sheet.png"

@onready var sprite: AnimatedSprite2D = $Sprite

var aim_direction: Vector2 = Vector2.RIGHT
var move_velocity: Vector2 = Vector2.ZERO
var is_dashing: bool = false

var _seal_angle: float = 0.0
var _flash_amount: float = 0.0
var _afterimages: Array[Dictionary] = []


func _ready() -> void:
	_setup_sprite_frames()


func _setup_sprite_frames() -> void:
	if sprite == null:
		return
	var tex := load(KUROHA_SHEET_PATH) as Texture2D
	if tex == null:
		return

	var frames := SpriteFrames.new()
	frames.add_animation(&"idle")
	frames.set_animation_speed(&"idle", 6.0)
	frames.set_animation_loop(&"idle", true)

	frames.add_animation(&"walk")
	frames.set_animation_speed(&"walk", 10.0)
	frames.set_animation_loop(&"walk", true)

	for col in 4:
		var idle_atlas := AtlasTexture.new()
		idle_atlas.atlas = tex
		idle_atlas.region = Rect2(col * 32, 0, 32, 32)
		frames.add_frame(&"idle", idle_atlas)

		var walk_atlas := AtlasTexture.new()
		walk_atlas.atlas = tex
		walk_atlas.region = Rect2(col * 32, 32, 32, 32)
		frames.add_frame(&"walk", walk_atlas)

	sprite.sprite_frames = frames
	sprite.play(&"idle")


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
