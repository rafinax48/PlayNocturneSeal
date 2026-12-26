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
			if e.get("id") == &"library":
				print("ANCHOR_CHECK_EXT: door_pos=", e.get("door_pos"), " return_pos=", e.get("return_pos"), " label_y=", e.get("label_y"), " label_z=", e.get("label_z"))

	if p != null:
		# Stand cleanly beside the wide 5-step staircase, closer to library door so its label activates
		p.global_position = Vector3(12.25, 0.0, -10.55)
		p.velocity = Vector3.ZERO
	if cam != null:
		cam.call(&"snap_to_target")
		# Print projected screen height of dome finial (5.62m) at (13.4, 5.62, -15.12)
		var finial_world := Vector3(13.4, 5.62, -15.12)
		var sp: Vector2 = cam.unproject_position(finial_world)
		var vp: Vector2 = get_viewport().get_visible_rect().size
		print("FINIAL_PROJECTION: world=", finial_world, " screen=", sp, " vp=", vp, " behind=", cam.is_position_behind(finial_world))


func _load_interior() -> void:
	if _active_scene != null:
		_active_scene.queue_free()
		_active_scene = null
	GameManager.current_building_id = &"library"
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
		_save_shot("library_shell_exterior_ingame.png")
		_phase = 1
		_frames = 0
		_load_interior()
	elif _phase == 1 and _frames >= 24:
		_verify_interior_shell()
		_save_shot("library_shell_interior_ingame.png")
		print("FINAL_CHECK: gold=", PlayerProgress.gold, " mission='", str(PlayerProgress.active_mission.get("title", "")), "'")
		get_tree().quit(0)


func _verify_interior_shell() -> void:
	var p := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	var world := _active_scene.get_node_or_null("World")
	var aurelia: Node3D = null
	var exit_door: Node3D = null
	if world != null:
		for ch in world.get_children():
			if ch.get(&"npc_name") == "Aurelia":
				aurelia = ch as Node3D
			elif ch.get(&"interaction_mode") == &"exit_building":
				exit_door = ch as Node3D

	if aurelia != null:
		print("AURELIA_CHECK: found=true pos=", aurelia.position, " sprite_key=", aurelia.get(&"sprite_key"))
	if exit_door != null:
		print("EXIT_ANCHOR_CHECK: pos=", exit_door.position)

	if p != null:
		# Walk test across front, center, west, east
		var reached: int = 0
		var waypoints: Array[Vector3] = [
			Vector3(3.2, 0.0, 2.2),
			Vector3(3.2, 0.0, -1.2),
			Vector3(0.0, 0.0, -1.8),
			Vector3(-3.2, 0.0, -1.2),
			Vector3(-3.2, 0.0, 2.2),
			Vector3(0.45, 0.0, 2.85),
		]
		for wp in waypoints:
			if _walk_player_toward(p, wp, 90):
				reached += 1

		# Push directly toward decorative NE StairBlocker (x = +3.80..+4.92, z = -2.85..-1.95)
		p.global_position = Vector3(4.36, 0.0, -1.10)
		for _step in range(30):
			p.velocity = Vector3(0.0, 0.0, -5.0)
			p.move_and_slide()
		var blocked_z: float = p.global_position.z
		print("STAIR_BLOCKER_CHECK: end_pos=", p.global_position, " blocked=", (blocked_z > -1.95))

		# Return to clean viewing spot for screenshot
		p.global_position = Vector3(0.45, 0.0, 2.85)
		p.velocity = Vector3.ZERO
		print("WALK_CHECK: reached=", reached, "/", waypoints.size())

	# Test dialogue opens via DialogueBox
	var dlg := _active_scene.get_node_or_null("UILayer/DialogueBox") as Control
	if dlg != null and aurelia != null:
		dlg.call(&"start_dialogue", "librarian")
		print("DIALOGUE_CHECK: open=", dlg.visible)
		dlg.visible = false

	# Reset camera nicely before saving shot
	var cam := _active_scene.get_node_or_null("HD2DCamera3D") as Camera3D
	if cam != null:
		cam.call(&"snap_to_target")


func _walk_player_toward(p: CharacterBody3D, target: Vector3, max_steps: int) -> bool:
	for _i in range(max_steps):
		var delta := Vector3(target.x - p.global_position.x, 0.0, target.z - p.global_position.z)
		if delta.length() < 0.25:
			p.velocity = Vector3.ZERO
			return true
		var dir := delta.normalized()
		p.velocity = dir * 6.0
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
