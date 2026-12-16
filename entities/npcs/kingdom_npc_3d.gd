extends Node3D

signal interacted(npc: Node3D)

const NPC_SPRITES := {
	&"blacksmith": "res://assets/sprites/npcs/blacksmith.png",
	&"weapon_merchant": "res://assets/sprites/npcs/weapon_merchant.png",
	&"alchemist": "res://assets/sprites/npcs/alchemist.png",
	&"guildmaster": "res://assets/sprites/npcs/guildmaster.png",
	&"royal_guard": "res://assets/sprites/npcs/royal_guard.png",
	&"town_bard": "res://assets/sprites/npcs/town_bard.png",
}

const PORTAL_VORTEX_SHADER := "res://assets/shaders/shrine_portal_vortex.gdshader"
const CASTLE_STONE_ALBEDO := "res://assets/textures/hd2d/castle_stone_albedo.png"
const CASTLE_STONE_NORMAL := "res://assets/textures/hd2d/castle_stone_normal.png"
const SOFT_GLOW_TEX := "res://assets/textures/hd2d/soft_glow.png"

@export var npc_name: String = "NPC"
@export var npc_role: String = "Citizen"
@export var sprite_key: StringName = &"royal_guard"
@export var interaction_mode: StringName = &"dialogue"
@export var dialogue_id: String = "royal_guard"
@export var is_gate: bool = false
@export var is_door: bool = false
@export var building_id: StringName = &""
@export var door_prompt_text: String = "[E] Masuk"
@export var accent_color: Color = Color(0.98, 0.82, 0.42, 1.0)
@export var wander_points: Array[Vector3] = []

@onready var sprite: AnimatedSprite3D = $Sprite
@onready var name_label: Label3D = $NameLabel
@onready var prompt_label: Label3D = $PromptLabel

var _is_highlighted: bool = false
var _wp_index: int = 0
var _pause_timer: float = 0.0
var _pulse_time: float = 0.0

var _door_ring: MeshInstance3D = null
var _indicator_label: Label3D = null
var _player_ref: Node3D = null


func _ready() -> void:
	add_to_group(&"lobby_interactable")
	name_label.text = "%s\n[%s]" % [npc_name, npc_role]
	name_label.modulate = accent_color
	name_label.fixed_size = true
	prompt_label.fixed_size = true
	prompt_label.visible = false

	if is_gate:
		prompt_label.text = "[E] Masuk Gerbang"
		name_label.pixel_size = 0.00062
		name_label.font_size = 24
		name_label.position.y = 3.85
		prompt_label.position.y = 4.35
		name_label.visible = true
	elif is_door:
		prompt_label.text = door_prompt_text
		name_label.position.y = 1.45
		prompt_label.position.y = 1.95
		name_label.modulate.a = 0.0
		name_label.visible = false
	else:
		prompt_label.text = "[E] Bicara / Buka"
		name_label.position.y = 2.05
		prompt_label.position.y = 2.58
		name_label.modulate.a = 0.0
		name_label.visible = false
		_setup_indicator_label()

	_setup_visuals()


func _load_texture_safe(res_path: String, min_width: int = 32) -> Texture2D:
	var tex := load(res_path) as Texture2D
	if tex != null and tex.get_width() >= min_width:
		return tex
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return tex


func _setup_indicator_label() -> void:
	_indicator_label = Label3D.new()
	_indicator_label.name = "IndicatorDots"
	_indicator_label.text = "..."
	_indicator_label.fixed_size = true
	_indicator_label.pixel_size = 0.00045
	_indicator_label.font_size = 18
	_indicator_label.outline_size = 5
	_indicator_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_indicator_label.no_depth_test = true
	_indicator_label.modulate = Color(0.98, 0.94, 0.84, 0.90)
	_indicator_label.position = Vector3(0.0, 1.95, 0.0)
	_indicator_label.visible = false
	add_child(_indicator_label)


func _setup_contact_shadow() -> void:
	var glow_tex := _load_texture_safe(SOFT_GLOW_TEX, 16)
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


func _setup_visuals() -> void:
	if is_gate:
		sprite.visible = false
		_build_gate_portal()
		return
	if is_door:
		sprite.visible = false
		_build_door_marker()
		return

	var path: String = str(NPC_SPRITES.get(sprite_key, NPC_SPRITES[&"royal_guard"]))
	var tex := _load_texture_safe(path, 128)
	if tex == null:
		return

	var fw: int = maxi(1, tex.get_width() / 2)
	var fh: int = maxi(1, tex.get_height())

	var sf := SpriteFrames.new()
	sf.add_animation(&"idle")
	sf.set_animation_speed(&"idle", 3.0)
	sf.set_animation_loop(&"idle", true)

	for col in 2:
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(col * fw, 0, fw, fh)
		sf.add_frame(&"idle", atlas)

	sprite.sprite_frames = sf
	sprite.pixel_size = 1.68 / float(fh)
	sprite.position.y = 0.84
	sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)
	sprite.play(&"idle")
	_setup_contact_shadow()


func _build_door_marker() -> void:
	# Delicate hovering golden diamond marker shown ONLY when player approaches door
	var diamond := BoxMesh.new()
	diamond.size = Vector3(0.24, 0.24, 0.24)
	var d_mat := StandardMaterial3D.new()
	d_mat.albedo_color = accent_color
	d_mat.emission_enabled = true
	d_mat.emission = accent_color
	d_mat.emission_energy_multiplier = 1.35
	d_mat.roughness = 0.3

	_door_ring = MeshInstance3D.new()
	_door_ring.mesh = diamond
	_door_ring.material_override = d_mat
	_door_ring.position = Vector3(0.0, 1.15, 0.0)
	_door_ring.rotation_degrees = Vector3(35.0, 45.0, 35.0)
	_door_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_door_ring.visible = false
	add_child(_door_ring)


func _build_gate_portal() -> void:
	var stone_mat := StandardMaterial3D.new()
	var stone_tex := _load_texture_safe(CASTLE_STONE_ALBEDO, 32)
	var stone_norm := _load_texture_safe(CASTLE_STONE_NORMAL, 32)
	if stone_tex != null:
		stone_mat.albedo_texture = stone_tex
		stone_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	stone_mat.albedo_color = Color(0.46, 0.44, 0.54, 1.0)
	stone_mat.roughness = 0.86
	stone_mat.uv1_scale = Vector3(1.4, 2.2, 1.0)
	if stone_norm != null:
		stone_mat.normal_enabled = true
		stone_mat.normal_texture = stone_norm
		stone_mat.normal_scale = 1.1

	var gold_trim := StandardMaterial3D.new()
	gold_trim.albedo_color = Color(0.84, 0.68, 0.34, 1.0)
	gold_trim.metallic = 0.55
	gold_trim.roughness = 0.38

	# Stepped dark stone dais
	var dais := CylinderMesh.new()
	dais.top_radius = 2.15
	dais.bottom_radius = 2.30
	dais.height = 0.14
	dais.radial_segments = 20
	var dais_mi := MeshInstance3D.new()
	dais_mi.mesh = dais
	dais_mi.material_override = stone_mat
	dais_mi.position = Vector3(0.0, 0.07, 0.0)
	dais_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(dais_mi)

	var step := CylinderMesh.new()
	step.top_radius = 1.85
	step.bottom_radius = 1.92
	step.height = 0.10
	step.radial_segments = 20
	var step_mi := MeshInstance3D.new()
	step_mi.mesh = step
	step_mi.material_override = stone_mat
	step_mi.position = Vector3(0.0, 0.19, 0.0)
	step_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(step_mi)

	# Twin carved stone pillars with capitals & golden charm bands
	var pillar_mesh := BoxMesh.new()
	pillar_mesh.size = Vector3(0.48, 3.3, 0.48)
	var cap_mesh := BoxMesh.new()
	cap_mesh.size = Vector3(0.64, 0.24, 0.64)
	var band_mesh := BoxMesh.new()
	band_mesh.size = Vector3(0.54, 0.14, 0.54)

	var pillar_xs: Array[float] = [-1.45, 1.45]
	for px in pillar_xs:
		var pil := MeshInstance3D.new()
		pil.mesh = pillar_mesh
		pil.material_override = stone_mat
		pil.position = Vector3(px, 1.75, 0.0)
		pil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(pil)

		var cap := MeshInstance3D.new()
		cap.mesh = cap_mesh
		cap.material_override = stone_mat
		cap.position = Vector3(px, 3.32, 0.0)
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(cap)

		var band := MeshInstance3D.new()
		band.mesh = band_mesh
		band.material_override = gold_trim
		band.position = Vector3(px, 2.45, 0.0)
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(band)

	# Arched lintel cap connecting both pillars
	var lintel := BoxMesh.new()
	lintel.size = Vector3(3.65, 0.38, 0.62)
	var lintel_mi := MeshInstance3D.new()
	lintel_mi.mesh = lintel
	lintel_mi.material_override = stone_mat
	lintel_mi.position = Vector3(0.0, 3.45, 0.0)
	lintel_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(lintel_mi)

	var crest := BoxMesh.new()
	crest.size = Vector3(2.40, 0.26, 0.42)
	var crest_mi := MeshInstance3D.new()
	crest_mi.mesh = crest
	crest_mi.material_override = gold_trim
	crest_mi.position = Vector3(0.0, 3.74, 0.0)
	crest_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(crest_mi)

	# Translucent swirling occult vortex shader material
	var portal_shader := load(PORTAL_VORTEX_SHADER) as Shader
	var veil_mat := ShaderMaterial.new()
	veil_mat.shader = portal_shader

	# Vertical translucent vortex veil framed inside the stone arch
	var veil := QuadMesh.new()
	veil.size = Vector2(2.5, 2.9)
	var veil_mi := MeshInstance3D.new()
	veil_mi.mesh = veil
	veil_mi.material_override = veil_mat
	veil_mi.position = Vector3(0.0, 1.65, 0.0)
	veil_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(veil_mi)

	# Soft floor arcane rune projection at the dais center
	var floor_disc := QuadMesh.new()
	floor_disc.size = Vector2(2.5, 2.5)
	var floor_mi := MeshInstance3D.new()
	floor_mi.mesh = floor_disc
	floor_mi.material_override = veil_mat
	floor_mi.position = Vector3(0.0, 0.25, 0.0)
	floor_mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	floor_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_mi)

	var gate_light := OmniLight3D.new()
	gate_light.light_color = Color(0.84, 0.46, 0.94, 1.0)
	gate_light.light_energy = 1.9
	gate_light.omni_range = 9.0
	gate_light.omni_attenuation = 1.1
	gate_light.position = Vector3(0.0, 1.85, 0.55)
	add_child(gate_light)


func _process(delta: float) -> void:
	_pulse_time += delta
	_update_proximity_labels(delta)

	if is_gate:
		return

	if is_door:
		if _door_ring != null and _door_ring.visible:
			_door_ring.position.y = 1.15 + sin(_pulse_time * 3.4) * 0.08
			_door_ring.rotate_y(delta * 1.8)
		return

	if wander_points.size() >= 2 and not _is_highlighted:
		if _pause_timer > 0.0:
			_pause_timer -= delta
		else:
			var target := wander_points[_wp_index]
			var diff := Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
			var dist := diff.length()
			if dist < 0.18:
				_wp_index = (_wp_index + 1) % wander_points.size()
				_pause_timer = randf_range(2.0, 3.8)
			else:
				var dir := diff / dist
				global_position += dir * 1.45 * delta
				if not is_zero_approx(dir.x):
					sprite.flip_h = dir.x < 0.0


func _update_proximity_labels(delta: float) -> void:
	if _player_ref == null or not is_instance_valid(_player_ref):
		_player_ref = get_tree().get_first_node_in_group(&"lobby_player") as Node3D

	var dist: float = 999.0
	if _player_ref != null:
		var dx: float = _player_ref.global_position.x - global_position.x
		var dz: float = _player_ref.global_position.z - global_position.z
		dist = sqrt(dx * dx + dz * dz)

	if is_gate:
		var target_alpha: float = 1.0 if dist <= 16.0 else 0.0
		name_label.modulate.a = move_toward(name_label.modulate.a, target_alpha, delta * 5.0)
		name_label.visible = name_label.modulate.a > 0.02
		return

	if is_door:
		var show_door_name: bool = _is_highlighted or dist <= 3.1
		var target_a: float = 1.0 if show_door_name else 0.0
		name_label.modulate.a = move_toward(name_label.modulate.a, target_a, delta * 6.5)
		name_label.visible = name_label.modulate.a > 0.02
		return

	var show_full_name: bool = _is_highlighted or dist <= 3.2
	var show_dots: bool = (not show_full_name) and (dist <= 8.5)
	var target_npc_a: float = 1.0 if show_full_name else 0.0
	name_label.modulate.a = move_toward(name_label.modulate.a, target_npc_a, delta * 7.0)
	name_label.visible = name_label.modulate.a > 0.02
	if _indicator_label != null:
		_indicator_label.visible = show_dots


func set_highlighted(active: bool) -> void:
	_is_highlighted = active
	prompt_label.visible = active
	if is_door and _door_ring != null:
		_door_ring.visible = active


func trigger_interact(actor: Node3D) -> void:
	if not is_gate and not is_door and actor != null:
		sprite.flip_h = actor.global_position.x < global_position.x
	interacted.emit(self)
