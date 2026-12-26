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
			if e.get("id") == &"noble_manor":
				print("ANCHOR_CHECK_EXT: door_pos=", e.get("door_pos"), " return_pos=", e.get("return_pos"), " label_y=", e.get("label_y"), " label_z=", e.get("label_z"))

	if p != null:
		p.global_position = Vector3(-7.05, 0.0, -10.55)
		p.velocity = Vector3.ZERO
	if cam != null:
		cam.call(&"snap_to_target")
		var turret_finial := Vector3(-6.2 + 2.10, 5.44, -12.6 - 1.75)
		var sp: Vector2 = cam.unproject_position(turret_finial)
		print("TURRET_PROJECTION: world=", turret_finial, " screen=", sp, " vp=", get_viewport().get_visible_rect().size, " behind=", cam.is_position_behind(turret_finial))


func _load_interior() -> void:
	if _active_scene != null:
		_active_scene.queue_free()
		_active_scene = null
	GameManager.current_building_id = &"noble_manor"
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

	if _phase == 0 and _frames >= 24:
		_save_shot("noble_manor_final_exterior_ingame.png")
		_phase = 1
		_frames = 0
		_load_interior()
	elif _phase == 1 and _frames >= 24:
		_verify_interior()
		_save_shot("noble_manor_final_interior_ingame.png")
		print("FINAL_CHECK: gold=", PlayerProgress.gold, " mission='", str(PlayerProgress.active_mission.get("title", "")), "'")
		get_tree().quit(0)


func _verify_interior() -> void:
	var p := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	var cam := _active_scene.get_node_or_null("HD2DCamera3D") as Camera3D
	var world := _active_scene.get_node_or_null("World")
	var valerian: Node3D = null
	var exit_door: Node3D = null
	if world != null:
		for ch in world.get_children():
			if ch.get(&"npc_name") == "Lord Valerian":
				valerian = ch as Node3D
			elif ch.get(&"interaction_mode") == &"exit_building":
				exit_door = ch as Node3D

	if valerian != null:
		print("VALERIAN_CHECK: found=true pos=", valerian.position, " sprite_key=", valerian.get(&"sprite_key"))
	if exit_door != null:
		print("EXIT_ANCHOR_CHECK: pos=", exit_door.position)

	# Verify exact OmniLight3D count inside RoomRoot (must be <= 3)
	var room_root := _active_scene.get_node_or_null("RoomRoot")
	var omni_count: int = 0
	if room_root != null:
		omni_count = _count_omnis(room_root)
	print("OMNILIGHT_COUNT: ", omni_count)

	if p != null:
		var reached: int = 0
		var waypoints: Array[Vector3] = [
			Vector3(1.10, 0.0, 2.20),
			Vector3(1.30, 0.0, 0.25),
			Vector3(0.45, 0.0, -1.55),
			Vector3(-1.35, 0.0, -1.45),
			Vector3(-1.35, 0.0, 1.95),
			Vector3(-0.45, 0.0, 2.75),
		]
		for wp in waypoints:
			if _walk_player_toward(p, wp, 95):
				reached += 1

		# Push north toward decorative NE StairBlocker (x = +1.60..+5.32, z = -2.96..-2.04)
		p.global_position = Vector3(3.40, 0.0, -1.20)
		for _step in range(30):
			p.velocity = Vector3(0.0, 0.0, -5.0)
			p.move_and_slide()
		print("STAIR_BLOCKER_CHECK: end_pos=", p.global_position, " blocked=", (p.global_position.z > -2.05))

		# Push west toward dining table collider (table center -3.25, half_x 0.69 -> east face -2.56)
		p.global_position = Vector3(-1.20, 0.0, 0.55)
		for _step in range(30):
			p.velocity = Vector3(-5.0, 0.0, 0.0)
			p.move_and_slide()
		print("TABLE_COLLIDER_CHECK: end_pos=", p.global_position, " blocked=", (p.global_position.x > -2.62))

		# Push north toward silver sideboard collider (center -4.22, -3.62, half_z 0.31 -> south face -3.31)
		p.global_position = Vector3(-4.22, 0.0, -1.65)
		for _step in range(40):
			p.velocity = Vector3(0.0, 0.0, -5.0)
			p.move_and_slide()
		print("SIDEBOARD_COLLIDER_CHECK: end_pos=", p.global_position, " blocked=", (p.global_position.z > -3.35))

		# Push east toward study desk collider (center +3.95, 1.72, half_x 0.81 -> west face +3.14)
		p.global_position = Vector3(2.10, 0.0, 1.72)
		for _step in range(30):
			p.velocity = Vector3(5.0, 0.0, 0.0)
			p.move_and_slide()
		print("DESK_COLLIDER_CHECK: end_pos=", p.global_position, " blocked=", (p.global_position.x < 3.20))

		p.global_position = Vector3(-0.45, 0.0, 2.75)
		p.velocity = Vector3.ZERO
		print("WALK_CHECK: reached=", reached, "/", waypoints.size())

	var dlg := _active_scene.get_node_or_null("UILayer/DialogueBox") as Control
	if dlg != null and valerian != null:
		dlg.call(&"start_dialogue", "noble_lord")
		print("DIALOGUE_CHECK: open=", dlg.visible)
		dlg.visible = false

	if cam != null:
		cam.call(&"snap_to_target")


func _count_omnis(n: Node) -> int:
	var c: int = 1 if (n is OmniLight3D) else 0
	for ch in n.get_children():
		c += _count_omnis(ch)
	return c


func _walk_player_toward(p: CharacterBody3D, target: Vector3, max_steps: int) -> bool:
	for _i in range(max_steps):
		var delta := Vector3(target.x - p.global_position.x, 0.0, target.z - p.global_position.z)
		if delta.length() < 0.25:
			p.velocity = Vector3.ZERO
			return true
		p.velocity = delta.normalized() * 6.0
		p.move_and_slide()
	return (Vector2(target.x - p.global_position.x, target.z - p.global_position.z).length() < 0.6)


func _save_shot(filename: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img != null and not img.is_empty():
		var out_path := ARTIFACT_DIR + filename
		var err := img.save_png(out_path)
		print("SAVED_SHOT: ", out_path, " err=", err, " size=", img.get_size())
	else:
		print("SAVED_SHOT_FAIL: ", filename)
