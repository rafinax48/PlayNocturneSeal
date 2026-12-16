extends Node2D

static var _frames_cache: Dictionary = {}

const STYLE_CONFIG := {
	&"wisp": ["res://assets/sprites/enemies/shadow_wisp.png", Vector2i(32, 32), 5.0, 1.35, -4.0],
	&"acolyte": ["res://assets/sprites/enemies/cursed_acolyte.png", Vector2i(32, 32), 5.0, 1.35, -6.0],
	&"oni": ["res://assets/sprites/enemies/oni_brute.png", Vector2i(48, 48), 4.0, 1.45, -8.0],
	&"kitsune": ["res://assets/sprites/enemies/kitsune_phantom.png", Vector2i(32, 32), 6.0, 1.35, -5.0],
	&"crow": ["res://assets/sprites/enemies/plague_crow.png", Vector2i(32, 32), 7.0, 1.35, -6.0],
	&"samurai": ["res://assets/sprites/enemies/bone_samurai.png", Vector2i(32, 32), 5.0, 1.4, -6.0],
	&"lantern": ["res://assets/sprites/enemies/lantern_specter.png", Vector2i(32, 32), 5.0, 1.35, -5.0],
	&"tengu": ["res://assets/sprites/enemies/crimson_tengu.png", Vector2i(32, 32), 6.0, 1.4, -6.0],
	&"marionette": ["res://assets/sprites/enemies/soul_marionette.png", Vector2i(32, 32), 5.0, 1.35, -6.0],
	&"jorogumo": ["res://assets/sprites/enemies/jorogumo_weaver.png", Vector2i(32, 32), 6.0, 1.4, -5.0],
	&"void_stalker": ["res://assets/sprites/enemies/void_stalker.png", Vector2i(32, 32), 6.0, 1.4, -5.0],
	&"blood_priest": ["res://assets/sprites/enemies/blood_priest.png", Vector2i(48, 48), 4.0, 1.45, -8.0],
	&"dullahan": ["res://assets/sprites/enemies/dullahan_knight.png", Vector2i(48, 48), 4.0, 1.48, -8.0],
	&"oni_shogun": ["res://assets/sprites/enemies/oni_shogun.png", Vector2i(48, 48), 4.0, 1.55, -10.0],
}

@onready var sprite: AnimatedSprite2D = $Sprite

var visual_style: StringName = &"wisp"
var primary_color: Color = Color(0.32, 0.2, 0.52, 1.0)
var glow_color: Color = Color(0.78, 0.36, 0.98, 1.0)
var body_radius: float = 12.0
var is_cursed: bool = false
var facing: float = 1.0

var _flash_amount: float = 0.0


func reset_visual() -> void:
	_flash_amount = 0.0
	is_cursed = false
	if sprite != null:
		if sprite.material is ShaderMaterial:
			(sprite.material as ShaderMaterial).set_shader_parameter(&"flash_amount", 0.0)
		_apply_style_sprite()
	queue_redraw()


func trigger_hit_flash() -> void:
	_flash_amount = 1.0
	if sprite != null and sprite.material is ShaderMaterial:
		(sprite.material as ShaderMaterial).set_shader_parameter(&"flash_amount", 1.0)


func _process(delta: float) -> void:
	if _flash_amount > 0.0:
		_flash_amount = maxf(0.0, _flash_amount - delta * 7.5)
		if sprite != null and sprite.material is ShaderMaterial:
			(sprite.material as ShaderMaterial).set_shader_parameter(&"flash_amount", _flash_amount)
	if sprite != null:
		sprite.flip_h = facing < 0.0
	queue_redraw()


func _apply_style_sprite() -> void:
	var sf := _get_sprite_frames(visual_style)
	if sf != null:
		sprite.sprite_frames = sf
		sprite.play(&"move")
	var cfg: Array = STYLE_CONFIG.get(visual_style, STYLE_CONFIG[&"wisp"])
	var sc := float(cfg[3])
	var off_y := float(cfg[4])
	sprite.scale = Vector2(sc, sc)
	sprite.offset = Vector2(0.0, off_y)


static func _get_sprite_frames(style: StringName) -> SpriteFrames:
	if _frames_cache.has(style):
		return _frames_cache[style] as SpriteFrames

	var cfg: Array = STYLE_CONFIG.get(style, STYLE_CONFIG[&"wisp"])
	var path: String = str(cfg[0])
	var cell_size: Vector2i = cfg[1]
	var fps: float = float(cfg[2])

	var tex := load(path) as Texture2D
	if tex == null:
		return null

	var sf := SpriteFrames.new()
	sf.add_animation(&"move")
	sf.set_animation_speed(&"move", fps)
	sf.set_animation_loop(&"move", true)

	for col in 2:
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(col * cell_size.x, 0, cell_size.x, cell_size.y)
		sf.add_frame(&"move", atlas)

	_frames_cache[style] = sf
	return sf


func _draw() -> void:
	draw_circle(Vector2(0, body_radius * 0.75), body_radius * 0.85, Color(0.02, 0.01, 0.05, 0.5))

	if is_cursed:
		draw_arc(Vector2(0, body_radius * 0.6), body_radius + 4.0, 0.0, TAU, 18, Color(0.68, 0.24, 0.95, 0.6), 1.6)
