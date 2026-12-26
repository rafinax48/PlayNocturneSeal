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
			if e.get("id") == &"tavern":
				print("ANCHOR_CHECK_EXT: door_pos=", e.get("door_pos"), " return_pos=", e.get("return_pos"), " label_y=", e.get("label_y"), " label_z=", e.get("label_z"))
		var tv_ext := kmap.find_child("TavernExterior", true, false)
		if tv_ext != null:
			print("EXT_OMNILIGHT_COUNT: ", _count_omnilights(tv_ext), " (budget <= 2) shadow_enabled=", _count_shadow_omnilights(tv_ext))

	if p != null:
		p.global_position = Vector3(-22.45, 0.0, -10.55)
		p.velocity = Vector3.ZERO
	if cam != null:
		cam.call(&"snap_to_target")
		var chimney_top := Vector3(-20.6 + 2.15, 5.28, -12.6 - 3.45)
		print("CHIMNEY_PROJECTION: screen=", cam.unproject_position(chimney_top), " vp=", get_viewport().get_visible_rect().size, " behind=", cam.is_position_behind(chimney_top))


func _load_interior() -> void:
	if _active_scene != null:
		_active_scene.queue_free()
		_active_scene = null
	GameManager.current_building_id = &"tavern"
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
		_save_shot("tavern_final_exterior_ingame.png")
		_phase = 1
		_frames = 0
		_load_interior()
	elif _phase == 1 and _frames >= 24:
		_verify_interior_full()
		_save_shot("tavern_final_interior_ingame.png")
		print("FINAL_CHECK: gold=", PlayerProgress.gold, " mission='", str(PlayerProgress.active_mission.get("title", "")), "'")
		get_tree().quit(0)


func _verify_interior_full() -> void:
	var p := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	var cam := _active_scene.get_node_or_null("HD2DCamera3D") as Camera3D
	var world := _active_scene.get_node_or_null("World")
	var tv_int := _active_scene.find_child("TavernInterior", true, false)
	if tv_int != null:
		print("OMNILIGHT_COUNT: ", _count_omnilights(tv_int), " (budget <= 3) shadow_enabled=", _count_shadow_omnilights(tv_int))

	var bram: Node3D = null
	var exit_door: Node3D = null
	if world != null:
		for ch in world.get_children():
			if ch.get(&"npc_name") == "Bram":
				bram = ch as Node3D
			elif ch.get(&"interaction_mode") == &"exit_building":
				exit_door = ch as Node3D

	if bram != null:
		print("BRAM_CHECK: found=true pos=", bram.position, " sprite_key=", bram.get(&"sprite_key"), " mode=", bram.get(&"interaction_mode"), " dialogue_id=", bram.get(&"dialogue_id"))
	if exit_door != null:
		print("EXIT_ANCHOR_CHECK: pos=", exit_door.position)
	if cam != null:
		print("ROOM_DOOR_1_PROJ: screen=", cam.unproject_position(Vector3(5.55, 2.34, -1.35)))
		print("ROOM_DOOR_2_PROJ: screen=", cam.unproject_position(Vector3(5.55, 2.34, 0.02)))

	if p != null:
		var reached: int = 0
		var waypoints: Array[Vector3] = [
			Vector3(-2.70, 0.0, -0.60), # Front of L-bar (within 2.65m talk radius of Bram!)
			Vector3(-3.00, 0.0, 1.05),  # West aisle between booths & Table A (>= 1.50m!)
			Vector3(-2.90, 0.0, 2.75),  # SW aisle past Table A
			Vector3(-0.05, 0.0, 1.95),  # Center south aisle between tables & exit
			Vector3(-0.05, 0.0, -0.65), # Center aisle between Table A & Table B up to stage!
			Vector3(3.05, 0.0, -0.65),  # East aisle between Table B & East Gallery
			Vector3(-0.10, 0.0, 1.65),  # Staging spot cleanly between Table A & Table B
		]
		for wi in range(waypoints.size()):
			var wp := waypoints[wi]
			var ok := _walk_player_toward(p, wp, 130)
			if ok:
				reached += 1
			else:
				print("WALK_MISS: wp#", wi, " target=", wp, " ended=", p.global_position)
		print("WALK_CHECK: reached=", reached, "/", waypoints.size())

		if bram != null:
			var dist_bar: float = Vector2(-2.70 - bram.position.x, -0.60 - bram.position.z).length()
			print("BRAM_REACH_CHECK: dist_across_bar=", dist_bar, " ok=", (dist_bar <= 2.65))

		# Collider checks
		print("COLLIDER_LBAR: blocked=", _push_blocked(p, Vector3(-2.70, 0.0, -0.45), Vector3(0.0, 0.0, -5.0), "z", -1.32))
		print("COLLIDER_BOOTH_WALL: blocked=", _push_blocked(p, Vector3(-4.15, 0.0, -0.25), Vector3(0.0, 0.0, 5.0), "z_lt", 0.35))
		print("COLLIDER_TABLE_A: blocked=", _push_blocked(p, Vector3(-1.58, 0.0, 2.25), Vector3(0.0, 0.0, -5.0), "z", 1.45))
		print("COLLIDER_TABLE_B: blocked=", _push_blocked(p, Vector3(1.45, 0.0, 1.70), Vector3(0.0, 0.0, -5.0), "z", 0.85))
		print("COLLIDER_HEARTH: blocked=", _push_blocked(p, Vector3(1.00, 0.0, -1.75), Vector3(0.0, 0.0, -5.0), "z", -2.98))
		print("COLLIDER_STAIR_BLOCKER: blocked=", _push_blocked(p, Vector3(3.10, 0.0, 1.85), Vector3(5.0, 0.0, 0.0), "x_lt", 4.05))
		print("COLLIDER_DRAFT_SCREEN: blocked=", _push_blocked(p, Vector3(2.25, 0.0, 1.55), Vector3(0.0, 0.0, 5.0), "z_lt", 2.55))

		# Position Kuroha cleanly in central-south dining aisle to compare prop scale!
		p.global_position = Vector3(-0.08, 0.0, 1.75)
		p.velocity = Vector3.ZERO

	var dlg := _active_scene.get_node_or_null("UILayer/DialogueBox") as Control
	if dlg != null and bram != null:
		dlg.call(&"start_dialogue", "tavern_keeper")
		print("DIALOGUE_CHECK: open=", dlg.visible)
		dlg.visible = false
	else:
		print("DIALOGUE_CHECK: open=false (missing)")

	if cam != null:
		cam.call(&"snap_to_target")


func _push_blocked(p: CharacterBody3D, start: Vector3, vel: Vector3, axis: String, limit: float) -> bool:
	p.global_position = start
	for _s in range(30):
		p.velocity = vel
		p.move_and_slide()
	if axis == "z":
		return p.global_position.z > limit
	elif axis == "z_lt":
		return p.global_position.z < limit
	elif axis == "x":
		return p.global_position.x > limit
	elif axis == "x_lt":
		return p.global_position.x < limit
	return false


func _count_omnilights(root: Node) -> int:
	var n: int = 0
	if root is OmniLight3D:
		n += 1
	for ch in root.get_children():
		n += _count_omnilights(ch)
	return n


func _count_shadow_omnilights(root: Node) -> int:
	var n: int = 0
	if root is OmniLight3D and (root as OmniLight3D).shadow_enabled:
		n += 1
	for ch in root.get_children():
		n += _count_shadow_omnilights(ch)
	return n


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
