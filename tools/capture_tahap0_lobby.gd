extends Node

const LOBBY_PATH := "res://stages/kingdom_lobby.tscn"
const ARTIFACT_DIR := "C:/Users/HERITAGE/.gemini/antigravity/brain/34008e0e-88ad-4812-9534-610d0b613787/"

var _lobby: Node = null
var _player: CharacterBody3D = null
var _cam: Camera3D = null
var _phase: int = 0
var _frames: int = 0
var _tag: String = "sebelum"


func _ready() -> void:
	var env_tag: String = OS.get_environment("CAPTURE_TAG").strip_edges()
	if not env_tag.is_empty():
		_tag = env_tag

	var packed := load(LOBBY_PATH) as PackedScene
	_lobby = packed.instantiate()
	add_child(_lobby)

	_player = _lobby.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	_cam = _lobby.get_node_or_null("HD2DCamera3D") as Camera3D
	var fade := _lobby.get_node_or_null("UILayer/FadeRect") as ColorRect
	if fade != null:
		fade.visible = false

	if _player != null:
		_player.global_position = Vector3(0.0, 0.0, -8.8)
	if _cam != null:
		_cam.call(&"snap_to_target")


func _process(_delta: float) -> void:
	_frames += 1
	var fade := _lobby.get_node_or_null("UILayer/FadeRect") as ColorRect
	if fade != null:
		fade.visible = false

	if _phase == 0 and _frames >= 16:
		_save_shot("tahap0_%s_plaza.png" % _tag)
		if _player != null:
			_player.global_position = Vector3(-7.2, 0.0, -10.5)
		if _cam != null:
			_cam.call(&"snap_to_target")
		_phase = 1
		_frames = 0
	elif _phase == 1 and _frames >= 22:
		_save_shot("tahap0_%s_closeup.png" % _tag)
		get_tree().quit(0)


func _save_shot(filename: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		var out_path: String = ARTIFACT_DIR + filename
		var err: int = img.save_png(out_path)
		print("CAPTURED:", out_path, " err=", err, " size=", img.get_size())
