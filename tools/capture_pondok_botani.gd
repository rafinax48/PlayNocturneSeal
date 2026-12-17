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
	var kmap := _active_scene.get_node_or_null("KingdomMap3D")
	if fade != null:
		fade.visible = false
	if kmap != null:
		var entrances: Array = kmap.call(&"get_building_entrances")
		for e_var in entrances:
			var e := e_var as Dictionary
			if e.get("id") == &"cottage_sw":
				print("ANCHOR_CHECK: door_pos=", e.get("door_pos"), " return_pos=", e.get("return_pos"))
	if p != null:
		# Stand cleanly at ReturnAnchor sidewalk in front of Pondok Botani door (x=-21.65, z=9.4)
		p.global_position = Vector3(-20.55, -1.2, 9.35)
	if cam != null:
		cam.call(&"snap_to_target")


func _load_interior() -> void:
	if _active_scene != null:
		_active_scene.queue_free()
		_active_scene = null
	GameManager.current_building_id = &"cottage_sw"
	var packed := load(INTERIOR_PATH) as PackedScene
	_active_scene = packed.instantiate()
	add_child(_active_scene)

	var fade := _active_scene.get_node_or_null("UILayer/FadeRect") as ColorRect
	if fade != null:
		fade.visible = false
	var cam := _active_scene.get_node_or_null("HD2DCamera3D") as Camera3D
	if cam != null:
		cam.call(&"snap_to_target")


func _process(_delta: float) -> void:
	_frames += 1
	if _active_scene != null:
		var fade := _active_scene.get_node_or_null("UILayer/FadeRect") as ColorRect
		if fade != null:
			fade.visible = false

	if _phase == 0 and _frames >= 18:
		_save_shot("pondok_botani_exterior_ingame.png")
		_phase = 1
		_frames = 0
		_load_interior()
	elif _phase == 1 and _frames >= 18:
		_save_shot("pondok_botani_interior_left_ingame.png")
		_verify_nona_and_walkability()
		_phase = 2
		_frames = 0
	elif _phase == 2 and _frames >= 14:
		_save_shot("pondok_botani_interior_glass_ingame.png")
		print("FINAL_CHECK: gold=", PlayerProgress.gold, " mission='", str(PlayerProgress.active_mission.get("title", "")), "'")
		get_tree().quit(0)


func _verify_nona_and_walkability() -> void:
	var p := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	var cam := _active_scene.get_node_or_null("HD2DCamera3D") as Camera3D
	var world := _active_scene.get_node_or_null("World")
	var nona: Node3D = null
	if world != null:
		for ch in world.get_children():
			if ch.get(&"npc_name") == "Nona":
				nona = ch as Node3D
				break
	if nona != null and p != null:
		nona.call(&"trigger_interact", p)
	var dlg := _active_scene.get_node_or_null("UILayer/DialogueBox") as Control
	var dlg_open: bool = dlg != null and dlg.visible
	if dlg != null and dlg.visible:
		dlg.visible = false
		if p != null:
			p.set(&"is_ui_locked", false)

	# Walk via physics move_and_slide around all 4 sides of Meja Semai Tengah + test table collision!
	var reached_waypoints: int = 0
	var hit_furniture: bool = false
	if p != null:
		var waypoints: Array[Vector3] = [
			Vector3(1.60, 0.0, 0.45),
			Vector3(1.60, 0.0, 2.00),
			Vector3(4.55, 0.0, 2.00),
			Vector3(4.55, 0.0, -1.10),
			Vector3(1.60, 0.0, -1.10),
			Vector3(2.05, 0.0, 1.35),
		]
		for wp in waypoints:
			if _walk_player_toward(p, wp, 60):
				reached_waypoints += 1

		# Push directly north toward Meja Semai Tengah (z=0.35, x=3.20) to verify furniture collision stops player
		p.global_position = Vector3(3.20, 0.0, 1.45)
		for _step in range(25):
			p.velocity = Vector3(0.0, 0.0, -5.0)
			p.move_and_slide()
			if p.get_slide_collision_count() > 0:
				hit_furniture = true
		var blocked_z: float = p.global_position.z

		# Position Kuroha inside glasshouse right beside Meja Semai Tengah for final shot
		p.global_position = Vector3(2.05, 0.0, 1.30)
		p.velocity = Vector3.ZERO
		if cam != null:
			cam.call(&"snap_to_target")
		print(
			"WALK_CHECK: nona_found=", nona != null,
			" dlg_open=", dlg_open,
			" waypoints=", reached_waypoints, "/", waypoints.size(),
			" furniture_collision=", hit_furniture,
			" blocked_z=", snappedf(blocked_z, 0.01)
		)


func _walk_player_toward(p: CharacterBody3D, target: Vector3, max_steps: int) -> bool:
	for _i in range(max_steps):
		var delta := Vector3(target.x - p.global_position.x, 0.0, target.z - p.global_position.z)
		if delta.length() < 0.20:
			return true
		p.velocity = delta.normalized() * 5.2
		p.move_and_slide()
	return Vector2(target.x - p.global_position.x, target.z - p.global_position.z).length() < 0.45


func _save_shot(filename: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		var out_path: String = ARTIFACT_DIR + filename
		var err: int = img.save_png(out_path)
		print("CAPTURED:", out_path, " err=", err, " size=", img.get_size())
