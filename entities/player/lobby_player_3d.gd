extends CharacterBody3D

const KUROHA_SHEET_PATH := "res://assets/sprites/characters/kuroha_sheet.png"
const INTERACT_RADIUS := 2.65
const GRAVITY := 26.0

@onready var sprite: AnimatedSprite3D = $Sprite
@onready var lantern: OmniLight3D = $LanternLight

var move_speed: float = 5.4
var is_ui_locked: bool = false

var _nearest_target: Node3D = null
var _light_time: float = 0.0


func _ready() -> void:
	add_to_group(&"lobby_player")
	_setup_sprite()
	_setup_contact_shadow()
	if lantern != null:
		lantern.omni_range = 4.6
		lantern.light_energy = 0.22
	floor_max_angle = 0.88
	floor_snap_length = 0.6


func _load_texture_safe(res_path: String) -> Texture2D:
	var tex := load(res_path) as Texture2D
	if tex != null and tex.get_width() >= 256:
		return tex
	var img := Image.load_from_file(ProjectSettings.globalize_path(res_path))
	if img != null and not img.is_empty():
		return ImageTexture.create_from_image(img)
	return tex


func _setup_sprite() -> void:
	var tex := _load_texture_safe(KUROHA_SHEET_PATH)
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
	sprite.pixel_size = 1.68 / float(fh)
	sprite.position.y = 0.84
	sprite.modulate = Color(0.74, 0.73, 0.76, 1.0)
	sprite.play(&"idle")


func _setup_contact_shadow() -> void:
	var glow_tex := _load_texture_safe("res://assets/textures/hd2d/soft_glow.png")
	var sh_mat := StandardMaterial3D.new()
	sh_mat.albedo_color = Color(0.01, 0.01, 0.03, 0.65)
	if glow_tex != null:
		sh_mat.albedo_texture = glow_tex
	sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sh_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var quad := QuadMesh.new()
	quad.size = Vector2(1.05, 0.72)

	var shadow_mi := MeshInstance3D.new()
	shadow_mi.name = "ContactShadow"
	shadow_mi.mesh = quad
	shadow_mi.material_override = sh_mat
	shadow_mi.position = Vector3(0.0, 0.025, 0.0)
	shadow_mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	shadow_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow_mi)


func _physics_process(delta: float) -> void:
	_light_time += delta
	if lantern != null:
		lantern.light_energy = 0.22 + sin(_light_time * 2.7) * 0.02

	if is_ui_locked:
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
		else:
			velocity.y = 0.0
		move_and_slide()
		if sprite.animation != &"idle":
			sprite.play(&"idle")
		return

	var input_dir := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	velocity.x = input_dir.x * move_speed
	velocity.z = input_dir.y * move_speed
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.2

	move_and_slide()

	var planar_speed_sq := velocity.x * velocity.x + velocity.z * velocity.z
	var desired := &"walk" if planar_speed_sq > 0.25 else &"idle"
	if sprite.animation != desired:
		sprite.play(desired)
	if not is_zero_approx(velocity.x):
		sprite.flip_h = velocity.x < 0.0

	_update_nearest_interactable()

	if _nearest_target != null and (Input.is_action_just_pressed(&"interact") or Input.is_action_just_pressed(&"dash")):
		_nearest_target.call(&"trigger_interact", self)


func _update_nearest_interactable() -> void:
	var best: Node3D = null
	var best_dist := INTERACT_RADIUS * INTERACT_RADIUS
	for node in get_tree().get_nodes_in_group(&"lobby_interactable"):
		if not (node is Node3D):
			continue
		var n3d := node as Node3D
		if absf(n3d.global_position.y - global_position.y) > 1.6:
			continue
		var dx := n3d.global_position.x - global_position.x
		var dz := n3d.global_position.z - global_position.z
		var d_sq := dx * dx + dz * dz
		if d_sq < best_dist:
			best_dist = d_sq
			best = n3d

	if best != _nearest_target:
		if _nearest_target != null and is_instance_valid(_nearest_target):
			_nearest_target.call(&"set_highlighted", false)
		_nearest_target = best
		if _nearest_target != null:
			_nearest_target.call(&"set_highlighted", true)
