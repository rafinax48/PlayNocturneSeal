extends Node2D

signal interacted(npc: Node2D)

const NPC_SPRITES := {
	&"blacksmith": "res://assets/sprites/npcs/blacksmith.png",
	&"weapon_merchant": "res://assets/sprites/npcs/weapon_merchant.png",
	&"alchemist": "res://assets/sprites/npcs/alchemist.png",
	&"guildmaster": "res://assets/sprites/npcs/guildmaster.png",
	&"royal_guard": "res://assets/sprites/npcs/royal_guard.png",
	&"town_bard": "res://assets/sprites/npcs/town_bard.png",
}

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
@export var wander_points: Array[Vector2] = []

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var name_label: Label = $NameLabel
@onready var prompt_label: Label = $PromptLabel

var _is_highlighted: bool = false
var _wp_index: int = 0
var _pause_timer: float = 0.0
var _pulse_time: float = 0.0


func _ready() -> void:
	add_to_group(&"lobby_interactable")
	name_label.text = "%s\n[%s]" % [npc_name, npc_role]
	name_label.add_theme_color_override(&"font_color", accent_color)
	prompt_label.visible = false
	if is_gate:
		prompt_label.text = "[E] Masuk Gerbang"
	elif is_door:
		prompt_label.text = door_prompt_text
	else:
		prompt_label.text = "[E] Bicara / Buka"
	_setup_sprite()


func _setup_sprite() -> void:
	if is_gate or is_door:
		sprite.visible = false
		return

	var path: String = str(NPC_SPRITES.get(sprite_key, NPC_SPRITES[&"royal_guard"]))
	var tex := load(path) as Texture2D
	if tex == null or tex.get_width() < 128:
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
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
	var s: float = 34.0 / float(fh)
	sprite.scale = Vector2(s, s)
	sprite.play(&"idle")


func _process(delta: float) -> void:
	_pulse_time += delta
	if is_gate or is_door:
		queue_redraw()
		return

	if wander_points.size() >= 2 and not _is_highlighted:
		if _pause_timer > 0.0:
			_pause_timer -= delta
		else:
			var target := wander_points[_wp_index]
			var diff := target - global_position
			var dist := diff.length()
			if dist < 4.0:
				_wp_index = (_wp_index + 1) % wander_points.size()
				_pause_timer = randf_range(2.0, 3.8)
			else:
				var dir := diff / dist
				global_position += dir * 42.0 * delta
				if not is_zero_approx(dir.x):
					sprite.flip_h = dir.x < 0.0


func _draw() -> void:
	if is_gate:
		var pulse := 1.0 + sin(_pulse_time * 3.2) * 0.08
		draw_circle(Vector2.ZERO, 34.0 * pulse, Color(0.68, 0.28, 0.96, 0.22))
		draw_arc(Vector2.ZERO, 28.0 * pulse, 0.0, TAU, 32, Color(0.95, 0.36, 0.62, 0.85), 2.5)
		draw_arc(Vector2.ZERO, 18.0 * pulse, _pulse_time, _pulse_time + TAU * 0.75, 24, Color(0.55, 0.85, 1.0, 0.8), 2.0)
	elif is_door:
		var a := 0.32 + 0.16 * sin(_pulse_time * 3.0)
		draw_circle(Vector2(0, 6), 14.0, Color(1.0, 0.82, 0.38, a * 0.45))
		draw_arc(Vector2(0, 6), 11.0, 0.0, TAU, 20, Color(accent_color.r, accent_color.g, accent_color.b, a + 0.25), 1.5)
	else:
		draw_circle(Vector2(0, 9), 8.0, Color(0.02, 0.01, 0.04, 0.5))


func set_highlighted(active: bool) -> void:
	_is_highlighted = active
	prompt_label.visible = active


func trigger_interact(actor: Node2D) -> void:
	if not is_gate and not is_door and actor != null:
		sprite.flip_h = actor.global_position.x < global_position.x
	interacted.emit(self)
