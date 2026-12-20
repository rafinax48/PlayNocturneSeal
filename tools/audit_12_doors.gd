extends Node

const LOBBY_PATH := "res://stages/kingdom_lobby.tscn"
const OUT_DIR := "C:/Users/HERITAGE/.gemini/antigravity/brain/34008e0e-88ad-4812-9534-610d0b613787/audit_doors/"

var _lobby: Node = null
var _entrances: Array = []
var _idx: int = 0
var _wait_frames: int = 0
var _positioned: bool = false


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var packed := load(LOBBY_PATH) as PackedScene
	_lobby = packed.instantiate()
	add_child(_lobby)

	var fade := _lobby.get_node_or_null("UILayer/FadeRect") as ColorRect
	if fade != null:
		fade.visible = false
	var kmap := _lobby.get_node_or_null("KingdomMap3D")
	if kmap != null:
		_entrances = kmap.call(&"get_building_entrances")
	print("AUDIT_12_COUNT:", _entrances.size())


func _process(_delta: float) -> void:
	if _lobby == null or _idx >= _entrances.size():
		if _idx >= _entrances.size():
			get_tree().quit(0)
		return

	var fade := _lobby.get_node_or_null("UILayer/FadeRect") as ColorRect
	if fade != null:
		fade.visible = false

	if not _positioned:
		var entry := _entrances[_idx] as Dictionary
		var dpos := entry["door_pos"] as Vector3
		var rpos := entry["return_pos"] as Vector2
		var p := _lobby.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
		var cam := _lobby.get_node_or_null("HD2DCamera3D") as Camera3D
		var kmap := _lobby.get_node_or_null("KingdomMap3D")
		var gy: float = dpos.y - 0.12
		if kmap != null:
			gy = float(kmap.call(&"get_ground_y_for_z", rpos.y))
		if p != null:
			# Stand slightly to the side (+1.45m) so Kuroha never hides the doorway under inspection
			p.global_position = Vector3(dpos.x + 1.45, gy, rpos.y)
			p.velocity = Vector3.ZERO
		if cam != null:
			cam.call(&"snap_to_target")
		_positioned = true
		_wait_frames = 0
		return

	_wait_frames += 1
	if _wait_frames >= 5:
		var entry := _entrances[_idx] as Dictionary
		var b_id: String = str(entry["id"])
		var img: Image = get_viewport().get_texture().get_image()
		if img != null:
			var fpath := OUT_DIR + "door_%s.png" % b_id
			img.save_png(fpath)
			print("AUDITED:", b_id, " door_pos=", entry["door_pos"])
		_idx += 1
		_positioned = false
