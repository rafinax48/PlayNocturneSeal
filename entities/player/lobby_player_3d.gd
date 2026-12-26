extends CharacterBody3D

const INTERACT_RADIUS := 2.65
const GRAVITY := 26.0
const ACCEL := 48.0
const FRICTION := 56.0

@onready var sprite: AnimatedSprite3D = $Sprite
@onready var lantern: OmniLight3D = $LanternLight

var move_speed: float = 5.4
var is_ui_locked: bool = false

var _nearest_target: Node3D = null
var _light_time: float = 0.0
var _facing: StringName = &"down"
var _is_4dir: bool = false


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
	var tex := _load_texture_safe(PlayerProgress.get_selected_mc_sheet_path())
	if tex == null:
		return

	var fw: int = maxi(1, tex.get_width() / 4)
	_is_4dir = tex.get_height() >= fw * 6
	var fh: int = fw if _is_4dir else maxi(1, tex.get_height() / 2)

	var sf := SpriteFrames.new()
	if _is_4dir:
		var row_specs := [
			[&"idle_down", 0, 5.5],
			[&"walk_down", 1, 8.5],
			[&"idle_up", 2, 5.5],
			[&"walk_up", 3, 8.5],
			[&"idle_right", 4, 5.5],
			[&"walk_right", 5, 9.0],
		]
		for spec in row_specs:
			var anim_name: StringName = spec[0]
			var row_idx: int = spec[1]
			var fps: float = spec[2]
			sf.add_animation(anim_name)
			sf.set_animation_speed(anim_name, fps)
			sf.set_animation_loop(anim_name, true)
			for col in 4:
				var at := AtlasTexture.new()
				at.atlas = tex
				at.region = Rect2(col * fw, row_idx * fh, fw, fh)
				sf.add_frame(anim_name, at)
	else:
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
	_apply_sprite_animation(false, 0.0)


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
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
		velocity.z = move_toward(velocity.z, 0.0, FRICTION * delta)
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
		else:
			velocity.y = 0.0
		move_and_slide()
		_apply_sprite_animation(false, 0.0)
		return

	var input_dir := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var target_vx := input_dir.x * move_speed
	var target_vz := input_dir.y * move_speed
	var rate := ACCEL if not input_dir.is_zero_approx() else FRICTION
	velocity.x = move_toward(velocity.x, target_vx, rate * delta)
	velocity.z = move_toward(velocity.z, target_vz, rate * delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.2

	move_and_slide()

	_update_facing_from_input(input_dir)
	var planar_speed := Vector2(velocity.x, velocity.z).length()
	var is_moving := not input_dir.is_zero_approx() or planar_speed > 0.35
	_apply_sprite_animation(is_moving, planar_speed)

	_update_nearest_interactable()

	if _nearest_target != null and (Input.is_action_just_pressed(&"interact") or Input.is_action_just_pressed(&"dash")):
		_nearest_target.call(&"trigger_interact", self)


func _update_facing_from_input(input_dir: Vector2) -> void:
	if input_dir.is_zero_approx():
		return
	var ax := absf(input_dir.x)
	var ay := absf(input_dir.y)
	if ax > ay + 0.01:
		_facing = &"right" if input_dir.x > 0.0 else &"left"
	elif ay > ax + 0.01:
		_facing = &"down" if input_dir.y > 0.0 else &"up"
	else:
		if _facing == &"up" and input_dir.y < 0.0:
			return
		if _facing == &"down" and input_dir.y > 0.0:
			return
		if _facing == &"left" and input_dir.x < 0.0:
			return
		if _facing == &"right" and input_dir.x > 0.0:
			return
		_facing = &"right" if input_dir.x > 0.0 else &"left"


func _apply_sprite_animation(is_moving: bool, planar_speed: float) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	var anim: StringName
	if _is_4dir:
		var prefix := "walk_" if is_moving else "idle_"
		match _facing:
			&"up":
				anim = StringName(prefix + "up")
				sprite.flip_h = false
			&"down":
				anim = StringName(prefix + "down")
				sprite.flip_h = false
			&"left":
				anim = StringName(prefix + "right")
				sprite.flip_h = true
			_:
				anim = StringName(prefix + "right")
				sprite.flip_h = false
	else:
		anim = &"walk" if is_moving else &"idle"
		if _facing == &"left":
			sprite.flip_h = true
		elif _facing == &"right":
			sprite.flip_h = false

	if sprite.animation != anim:
		sprite.play(anim)
	sprite.speed_scale = clampf(planar_speed / maxf(0.1, move_speed), 0.6, 1.15) if is_moving else 1.0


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
