extends CharacterBody2D

const KUROHA_SHEET_PATH := "res://assets/sprites/characters/kuroha_sheet.png"
const INTERACT_RADIUS := 86.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var lantern: PointLight2D = $PointLight2D

var move_speed: float = 210.0
var is_ui_locked: bool = false

var _nearest_target: Node2D = null
var _light_time: float = 0.0


func _ready() -> void:
	_setup_sprite()
	_setup_light()


func _setup_sprite() -> void:
	var tex := load(KUROHA_SHEET_PATH) as Texture2D
	if tex == null or tex.get_width() < 256:
		var img := Image.load_from_file(ProjectSettings.globalize_path(KUROHA_SHEET_PATH))
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	if tex == null:
		return

	var fw: int = maxi(1, tex.get_width() / 4)
	var fh: int = maxi(1, tex.get_height() / 2)

	var sf := SpriteFrames.new()
	sf.add_animation(&"idle")
	sf.set_animation_speed(&"idle", 6.0)
	sf.set_animation_loop(&"idle", true)

	sf.add_animation(&"walk")
	sf.set_animation_speed(&"walk", 10.0)
	sf.set_animation_loop(&"walk", true)

	for col in 4:
		var idle_at := AtlasTexture.new()
		idle_at.atlas = tex
		idle_at.region = Rect2(col * fw, 0, fw, fh)
		sf.add_frame(&"idle", idle_at)

		var walk_at := AtlasTexture.new()
		walk_at.atlas = tex
		walk_at.region = Rect2(col * fw, fh, fw, fh)
		sf.add_frame(&"walk", walk_at)

	sprite.sprite_frames = sf
	var s: float = 34.0 / float(fh)
	sprite.scale = Vector2(s, s)
	sprite.play(&"idle")


func _setup_light() -> void:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.92, 0.82, 1.0),
		Color(0.95, 0.72, 0.56, 0.45),
		Color(0.0, 0.0, 0.0, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.gradient = grad
	lantern.texture = tex
	lantern.texture_scale = 2.4
	lantern.color = Color(1.0, 0.85, 0.7, 1.0)
	lantern.energy = 1.05
	lantern.height = 38.0


func _physics_process(delta: float) -> void:
	_light_time += delta
	lantern.energy = 1.05 + sin(_light_time * 2.5) * 0.04

	if is_ui_locked:
		velocity = Vector2.ZERO
		if sprite.animation != &"idle":
			sprite.play(&"idle")
		return

	var input_dir := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	velocity = input_dir * move_speed
	move_and_slide()

	var is_moving := velocity.length_squared() > 25.0
	var desired := &"walk" if is_moving else &"idle"
	if sprite.animation != desired:
		sprite.play(desired)
	if not is_zero_approx(velocity.x):
		sprite.flip_h = velocity.x < 0.0

	_update_nearest_interactable()

	if _nearest_target != null and (Input.is_action_just_pressed(&"interact") or Input.is_action_just_pressed(&"dash")):
		_nearest_target.call(&"trigger_interact", self)


func _update_nearest_interactable() -> void:
	var best: Node2D = null
	var best_dist := INTERACT_RADIUS * INTERACT_RADIUS
	for node in get_tree().get_nodes_in_group(&"lobby_interactable"):
		if not (node is Node2D):
			continue
		var n2d := node as Node2D
		var d := n2d.global_position.distance_squared_to(global_position)
		if d < best_dist:
			best_dist = d
			best = n2d

	if best != _nearest_target:
		if _nearest_target != null and is_instance_valid(_nearest_target):
			_nearest_target.call(&"set_highlighted", false)
		_nearest_target = best
		if _nearest_target != null:
			_nearest_target.call(&"set_highlighted", true)
