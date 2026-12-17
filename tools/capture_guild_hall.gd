extends Node

const LOBBY_PATH := "res://stages/kingdom_lobby.tscn"
const INTERIOR_PATH := "res://stages/building_interior.tscn"
const ARTIFACT_DIR := "C:/Users/HERITAGE/.gemini/antigravity/brain/34008e0e-88ad-4812-9534-610d0b613787/"

var _active_scene: Node = null
var _phase: int = 0
var _frames: int = 0


func _ready() -> void:
	_load_exterior()


func _load_exterior() -> void:
	var packed := load(LOBBY_PATH) as PackedScene
	_active_scene = packed.instantiate()
	add_child(_active_scene)

	var p := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	var cam := _active_scene.get_node_or_null("HD2DCamera3D") as Camera3D
	var fade := _active_scene.get_node_or_null("UILayer/FadeRect") as ColorRect
	if fade != null:
		fade.visible = false
	if p != null:
		p.global_position = Vector3(6.2, 0.0, -8.8)
	if cam != null:
		cam.call(&"snap_to_target")


func _load_interior() -> void:
	if _active_scene != null:
		_active_scene.queue_free()
		_active_scene = null
	GameManager.current_building_id = &"guild_hall"
	var packed := load(INTERIOR_PATH) as PackedScene
	_active_scene = packed.instantiate()
	add_child(_active_scene)

	var p := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	var cam := _active_scene.get_node_or_null("HD2DCamera3D") as Camera3D
	var fade := _active_scene.get_node_or_null("UILayer/FadeRect") as ColorRect
	if fade != null:
		fade.visible = false
	if p != null:
		p.global_position = Vector3(0.0, 0.0, 0.45)
	if cam != null:
		cam.call(&"snap_to_target")


func _process(_delta: float) -> void:
	_frames += 1
	if _active_scene != null:
		var fade := _active_scene.get_node_or_null("UILayer/FadeRect") as ColorRect
		if fade != null:
			fade.visible = false

	if _phase == 0 and _frames >= 16:
		_save_shot("guild_hall_exterior_ingame.png")
		_phase = 1
		_frames = 0
		_load_interior()
	elif _phase == 1 and _frames >= 18:
		_save_shot("guild_hall_interior_ingame.png")
		_verify_guild_gameplay()
		get_tree().quit(0)


func _verify_guild_gameplay() -> void:
	var gold: int = PlayerProgress.gold
	var mission_title: String = str(PlayerProgress.active_mission.get("title", ""))
	var world := _active_scene.get_node_or_null("World")
	var aldric: Node3D = null
	if world != null:
		for ch in world.get_children():
			if ch.get(&"npc_name") == "Aldric":
				aldric = ch as Node3D
				break
	if aldric != null:
		aldric.call(&"trigger_interact", _active_scene.get_node_or_null("World/LobbyPlayer3D"))
	var modal := _active_scene.get_node_or_null("UILayer/KingdomShopModal") as Control
	var title_lbl := modal.get_node_or_null("Center/Panel/Margin/VBox/HeaderRow/TitleLabel") as Label if modal != null else null
	print(
		"GAMEPLAY_CHECK: gold=", gold,
		" mission='", mission_title, "'",
		" aldric_found=", aldric != null,
		" modal_open=", modal != null and modal.visible,
		" modal_title='", title_lbl.text if title_lbl != null else "", "'"
	)


func _save_shot(filename: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		var out_path: String = ARTIFACT_DIR + filename
		var err: int = img.save_png(out_path)
		print("CAPTURED:", out_path, " err=", err, " size=", img.get_size())
