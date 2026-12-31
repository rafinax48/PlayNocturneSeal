extends Node3D

const LOBBY_BGM_PATH := "res://assets/audio/bgm/kingdom_lobby.wav"
const NPC_SCENE := "res://entities/npcs/kingdom_npc_3d.tscn"

@onready var key_light: DirectionalLight3D = $KeyLight
@onready var kingdom_map: Node3D = $KingdomMap3D
@onready var world: Node3D = $World
@onready var lobby_player: CharacterBody3D = $World/LobbyPlayer3D
@onready var hd2d_camera: Camera3D = $HD2DCamera3D
@onready var lobby_hud: Control = $UILayer/LobbyHUD
@onready var dialogue_box: Control = $UILayer/DialogueBox
@onready var guild_card_modal: Control = $UILayer/GuildCardModal
@onready var shop_modal: Control = $UILayer/KingdomShopModal
@onready var fade_rect: ColorRect = $UILayer/FadeRect

var _is_transitioning: bool = false


func _ready() -> void:
	GameManager.set_state(GameManager.GameState.LOBBY)
	AudioManager.play_music(LOBBY_BGM_PATH, 0.8)
	get_viewport().use_occlusion_culling = true

	if key_light != null:
		key_light.rotation_degrees = Vector3(-42.0, -36.0, 0.0)

	var ret := GameManager.lobby_return_pos
	var ground_y: float = 0.0
	if kingdom_map != null:
		ground_y = float(kingdom_map.call(&"get_ground_y_for_z", ret.y))
	lobby_player.global_position = Vector3(ret.x, ground_y, ret.y)

	if hd2d_camera != null:
		hd2d_camera.call(&"snap_to_target")

	if kingdom_map != null:
		_spawn_building_doors()

	for child in world.get_children():
		if child.has_signal(&"interacted"):
			child.connect(&"interacted", Callable(self, &"_on_npc_interacted"))

	lobby_hud.connect(&"guild_card_requested", Callable(self, &"_open_guild_card"))
	dialogue_box.connect(&"dialogue_closed", Callable(self, &"_unlock_player"))
	guild_card_modal.connect(&"closed", Callable(self, &"_unlock_player"))
	shop_modal.connect(&"closed", Callable(self, &"_unlock_player"))

	fade_rect.visible = true
	fade_rect.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(fade_rect, "modulate:a", 0.0, 0.18)
	tw.tween_callback(func() -> void: fade_rect.visible = false)


func on_return_from_building() -> void:
	# Restores player position, HUD state, camera & fade when re-attaching preserved town scene
	_is_transitioning = false
	GameManager.set_state(GameManager.GameState.LOBBY)
	AudioManager.play_music(LOBBY_BGM_PATH, 0.8)
	var ret := GameManager.lobby_return_pos
	var ground_y: float = 0.0
	if kingdom_map != null:
		ground_y = float(kingdom_map.call(&"get_ground_y_for_z", ret.y))
	if lobby_player != null:
		lobby_player.set(&"is_ui_locked", false)
		lobby_player.global_position = Vector3(ret.x, ground_y, ret.y)
		lobby_player.velocity = Vector3.ZERO
	if hd2d_camera != null:
		hd2d_camera.call(&"snap_to_target")
	if lobby_hud != null and lobby_hud.has_method(&"_refresh"):
		lobby_hud.call(&"_refresh")
	if fade_rect != null:
		fade_rect.visible = true
		fade_rect.modulate.a = 1.0
		var tw := create_tween()
		tw.tween_property(fade_rect, "modulate:a", 0.0, 0.16)
		tw.tween_callback(func() -> void: fade_rect.visible = false)


func _spawn_building_doors() -> void:
	var door_scene := load(NPC_SCENE) as PackedScene
	if door_scene == null:
		return
	var entrances: Array = kingdom_map.call(&"get_building_entrances")
	for entry_var in entrances:
		var entry := entry_var as Dictionary
		var door := door_scene.instantiate() as Node3D
		door.position = entry["door_pos"] as Vector3
		door.set(&"npc_name", str(entry["name"]))
		door.set(&"npc_role", str(entry["role"]))
		door.set(&"is_door", true)
		door.set(&"building_id", entry["id"])
		door.set(&"interaction_mode", &"enter_building")
		door.set(&"door_prompt_text", "[E] Masuk")
		door.set(&"accent_color", entry["accent"] as Color)
		if float(entry.get("label_y", -1.0)) >= 0.0:
			door.set(&"door_label_y_override", float(entry["label_y"]))
		if not is_zero_approx(float(entry.get("label_z", 0.0))):
			door.set(&"door_label_z_override", float(entry["label_z"]))
		door.set_meta(&"return_pos", entry["return_pos"])
		world.add_child(door)


func _unhandled_input(event: InputEvent) -> void:
	if GameManager.state != GameManager.GameState.LOBBY or _is_transitioning:
		return
	if event.is_action_pressed(&"guild_card") and not dialogue_box.visible and not shop_modal.visible:
		if not guild_card_modal.visible:
			_open_guild_card()
			get_viewport().set_input_as_handled()


func _on_npc_interacted(npc: Node3D) -> void:
	if _is_transitioning or dialogue_box.visible or shop_modal.visible or guild_card_modal.visible:
		return

	var mode: StringName = npc.get(&"interaction_mode")
	if mode == &"enter_building":
		_is_transitioning = true
		lobby_player.set(&"is_ui_locked", true)
		var b_id: StringName = npc.get(&"building_id")
		var fallback_ret := Vector2(lobby_player.global_position.x, lobby_player.global_position.z)
		var ret_pos: Vector2 = npc.get_meta(&"return_pos", fallback_ret)
		fade_rect.visible = true
		fade_rect.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(fade_rect, "modulate:a", 1.0, 0.16)
		tw.tween_callback(func() -> void: GameManager.enter_building(b_id, ret_pos))
		return

	lobby_player.set(&"is_ui_locked", true)

	if mode == &"dialogue":
		var dlg_id: String = str(npc.get(&"dialogue_id"))
		dialogue_box.call(&"start_dialogue", dlg_id)
	else:
		shop_modal.call(&"open_mode", mode)


func _open_guild_card() -> void:
	if dialogue_box.visible or shop_modal.visible:
		return
	lobby_player.set(&"is_ui_locked", true)
	guild_card_modal.call(&"open_card")


func _unlock_player() -> void:
	lobby_player.set(&"is_ui_locked", false)
