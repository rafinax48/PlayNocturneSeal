extends Node

const LOBBY_PATH := "res://stages/kingdom_lobby.tscn"
const ARTIFACT_DIR := "C:/Users/HERITAGE/.gemini/antigravity/brain/34008e0e-88ad-4812-9534-610d0b613787/"

var _lobby: Node = null
var _phase: int = 0
var _frames: int = 0


func _ready() -> void:
	var packed := load(LOBBY_PATH) as PackedScene
	_lobby = packed.instantiate()
	add_child(_lobby)
	var fade := _lobby.get_node_or_null("UILayer/FadeRect") as ColorRect
	if fade != null:
		fade.visible = false
	_place_player(Vector3(14.55, -1.2, 9.25))


func _place_player(pos: Vector3) -> void:
	if _lobby == null:
		return
	var p := _lobby.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	var cam := _lobby.get_node_or_null("HD2DCamera3D") as Camera3D
	if p != null:
		p.global_position = pos
		p.velocity = Vector3.ZERO
	if cam != null:
		cam.call(&"snap_to_target")


func _process(_delta: float) -> void:
	if _lobby == null:
		return
	var fade := _lobby.get_node_or_null("UILayer/FadeRect") as ColorRect
	if fade != null:
		fade.visible = false
	_frames += 1

	if _phase == 0 and _frames >= 16:
		_save_shot("house_se_door_fixed.png")
		_phase = 1
		_frames = 0
		_place_player(Vector3(19.35, -1.2, 9.25))
	elif _phase == 1 and _frames >= 16:
		_save_shot("cottage_se_door_fixed.png")
		_phase = 2
		_frames = 0
		_place_player(Vector3(7.90, -1.2, 9.25))
	elif _phase == 2 and _frames >= 16:
		_save_shot("apothecary_door_fixed.png")
		get_tree().quit(0)


func _save_shot(filename: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		var out_path: String = ARTIFACT_DIR + filename
		var err: int = img.save_png(out_path)
		print("CAPTURED:", out_path, " err=", err, " size=", img.get_size())
