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
			if e.get("id") == &"house_sw":
				print("ANCHOR_CHECK_EXT: door_pos=", e.get("door_pos"), " return_pos=", e.get("return_pos"))

	# Stand cleanly near ReturnAnchor sidewalk in front of Rumah Kerajinan door (triggers door label without blocking porch)
	if p != null:
		p.global_position = Vector3(-14.62, -1.2, 9.25)
		p.velocity = Vector3.ZERO
	if cam != null:
		cam.call(&"snap_to_target")


func _load_interior(building_id: StringName) -> void:
	if _active_scene != null:
		_active_scene.queue_free()
		_active_scene = null
	GameManager.current_building_id = building_id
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

	if _phase == 0 and _frames == 14:
		_verify_porch_collision()
	if _phase == 0 and _frames >= 20:
		_save_shot("rumah_kerajinan_exterior_ingame.png")
		_phase = 1
		_frames = 0
		_load_interior(&"house_sw")
	elif _phase == 1 and _frames >= 20:
		_verify_house_interior()
		_save_shot("rumah_kerajinan_interior_ingame.png")
		_phase = 2
		_frames = 0
		_load_interior(&"guild_hall")
	elif _phase == 2 and _frames >= 20:
		_save_shot("guild_hall_interior_flame_ingame.png")
		print("FINAL_CHECK: gold=", PlayerProgress.gold, " mission='", str(PlayerProgress.active_mission.get("title", "")), "'")
		get_tree().quit(0)


func _verify_porch_collision() -> void:
	var p := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	var cam := _active_scene.get_node_or_null("HD2DCamera3D") as Camera3D
	if p != null:
		# Place Kuroha cleanly in front of open work porch (x = -12.0, z = 8.4) and push north toward porch (z = 7.4)
		p.global_position = Vector3(-12.0, -1.2, 8.4)
		var hit_porch: bool = false
		for _step in range(30):
			p.velocity = Vector3(0.0, 0.0, -5.0)
			p.move_and_slide()
			if p.get_slide_collision_count() > 0:
				hit_porch = true
		print("PORCH_COLLISION_CHECK: hit=", hit_porch, " blocked_z=", snappedf(p.global_position.z, 0.01))
		p.global_position = Vector3(-14.62, -1.2, 9.25)
		p.velocity = Vector3.ZERO
	if cam != null:
		cam.call(&"snap_to_target")


func _verify_house_interior() -> void:
	var p := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	var cam := _active_scene.get_node_or_null("HD2DCamera3D") as Camera3D
	var world := _active_scene.get_node_or_null("World")
	var mira: Node3D = null
	var exit_door: Node3D = null
	if world != null:
		for ch in world.get_children():
			if ch.get(&"npc_name") == "Mira":
				mira = ch as Node3D
			elif ch.get(&"interaction_mode") == &"exit_building":
				exit_door = ch as Node3D

	var mira_sprite_ok := false
	if mira != null:
		print("MIRA_CHECK: found=true pos=", mira.position, " sprite_key=", mira.get(&"sprite_key"))
		mira_sprite_ok = (mira.get(&"sprite_key") == &"artisan_mira")
	if exit_door != null:
		print("EXIT_ANCHOR_CHECK: pos=", exit_door.position)

	# Trigger Mira dialogue briefly to verify interaction works
	var dlg := _active_scene.get_node_or_null("UILayer/DialogueBox") as Control
	var dlg_open: bool = false
	if mira != null and p != null:
		mira.call(&"trigger_interact", p)
		dlg_open = (dlg != null and dlg.visible)
		if dlg != null and dlg.visible:
			dlg.visible = false
			p.set(&"is_ui_locked", false)

	# Test walkability across all 3 craft zones (Woodcraft -> Weaving -> Pottery -> Exit Door)
	var reached: int = 0
	var total_wp: int = 0
	var hit_table: bool = false
	if p != null:
		var waypoints: Array[Vector3] = [
			Vector3(-2.60, 0.0, 2.00),   # Woodcraft entrance aisle
			Vector3(-2.75, 0.0, -1.25),  # Woodcraft workbench aisle
			Vector3(0.0, 0.0, -1.10),    # Weaving front aisle near Mira
			Vector3(2.35, 0.0, -1.05),   # Pottery kiln/jar aisle
			Vector3(2.35, 0.0, 2.05),    # Pottery wheel aisle
			Vector3(0.15, 0.0, 2.25),    # Return to center exit doorway
		]
		total_wp = waypoints.size()
		for wp in waypoints:
			if _walk_player_toward(p, wp, 70):
				reached += 1

		# Push directly north toward center display table (x=0, z=0.35) to verify collider
		p.global_position = Vector3(0.0, 0.0, 1.45)
		for _step in range(24):
			p.velocity = Vector3(0.0, 0.0, -5.0)
			p.move_and_slide()
			if p.get_slide_collision_count() > 0:
				hit_table = true

		# Place Kuroha neatly near center-front exit/aisle for clean 3-zone overview screenshot
		p.global_position = Vector3(0.0, 0.0, 2.05)
		p.velocity = Vector3.ZERO
	if cam != null:
		cam.call(&"snap_to_target")
	print(
		"INTERIOR_WALK_CHECK: mira_sprite=", mira_sprite_ok,
		" dlg_open=", dlg_open,
		" waypoints=", reached, "/", total_wp,
		" table_collision=", hit_table
	)


func _walk_player_toward(p: CharacterBody3D, target: Vector3, max_steps: int) -> bool:
	for _i in range(max_steps):
		var delta := Vector3(target.x - p.global_position.x, 0.0, target.z - p.global_position.z)
		if delta.length() < 0.22:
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
