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
			if e.get("id") == &"blacksmith":
				print("ANCHOR_CHECK_EXT: door_pos=", e.get("door_pos"), " return_pos=", e.get("return_pos"), " label_y=", e.get("label_y"), " label_z=", e.get("label_z"))
		var bs_ext := kmap.find_child("BlacksmithExterior", true, false)
		if bs_ext != null:
			print("EXT_OMNILIGHT_COUNT: ", _count_omnilights(bs_ext), " (budget <= 2) shadow_enabled=", _count_shadow_omnilights(bs_ext))

	if p != null:
		# Stand cleanly beside the weathered oak Dutch door
		p.global_position = Vector3(-15.75, 0.0, -10.55)
		p.velocity = Vector3.ZERO
	if cam != null:
		cam.call(&"snap_to_target")
		var chimney_top := Vector3(-13.4 + 1.85, 5.22, -12.6 - 3.05)
		print("CHIMNEY_PROJECTION: screen=", cam.unproject_position(chimney_top), " vp=", get_viewport().get_visible_rect().size, " behind=", cam.is_position_behind(chimney_top))


func _load_interior() -> void:
	if _active_scene != null:
		_active_scene.queue_free()
		_active_scene = null
	GameManager.current_building_id = &"blacksmith"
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
		_save_shot("blacksmith_final_exterior_ingame.png")
		_phase = 1
		_frames = 0
		_load_interior()
	elif _phase == 1 and _frames >= 24:
		_verify_interior_full()
		_save_shot("blacksmith_final_interior_ingame.png")
		print("FINAL_CHECK: gold=", PlayerProgress.gold, " mission='", str(PlayerProgress.active_mission.get("title", "")), "'")
		get_tree().quit(0)


func _verify_interior_full() -> void:
	var p := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	var cam := _active_scene.get_node_or_null("HD2DCamera3D") as Camera3D
	var world := _active_scene.get_node_or_null("World")
	var bs_int := _active_scene.find_child("BlacksmithInterior", true, false)
	if bs_int != null:
		print("OMNILIGHT_COUNT: ", _count_omnilights(bs_int), " (budget <= 3) shadow_enabled=", _count_shadow_omnilights(bs_int))

	var borin: Node3D = null
	var exit_door: Node3D = null
	if world != null:
		for ch in world.get_children():
			if ch.get(&"npc_name") == "Borin":
				borin = ch as Node3D
			elif ch.get(&"interaction_mode") == &"exit_building":
				exit_door = ch as Node3D

	if borin != null:
		print("BORIN_CHECK: found=true pos=", borin.position, " sprite_key=", borin.get(&"sprite_key"), " mode=", borin.get(&"interaction_mode"))
	if exit_door != null:
		print("EXIT_ANCHOR_CHECK: pos=", exit_door.position)

	if p != null:
		var reached: int = 0
		var waypoints: Array[Vector3] = [
			Vector3(3.10, 0.0, 2.25),   # SE floor
			Vector3(3.10, 0.0, -0.45),  # East near NE alcove mouth
			Vector3(2.55, 0.0, -1.70),  # Behind Borin / east of hearth
			Vector3(-0.55, 0.0, -1.35), # Central north walkway in front of hearth
			Vector3(-2.65, 0.0, -0.40), # NW north gap past half-wall
			Vector3(-3.30, 0.0, 2.95),  # SW south gap behind half-wall
			Vector3(-0.35, 0.0, 2.55),  # Return to spawn
		]
		for wi in range(waypoints.size()):
			var wp := waypoints[wi]
			var ok := _walk_player_toward(p, wp, 120)
			if ok:
				reached += 1
			else:
				print("WALK_MISS: wp#", wi, " target=", wp, " ended=", p.global_position)
		print("WALK_CHECK: reached=", reached, "/", waypoints.size())

		# Collider checks
		print("COLLIDER_HEARTH: blocked=", _push_blocked(p, Vector3(-0.55, 0.0, -1.60), Vector3(0.0, 0.0, -5.0), "z", -2.85))
		print("COLLIDER_HALF_WALL: blocked=", _push_blocked(p, Vector3(-1.30, 0.0, 1.40), Vector3(-5.0, 0.0, 0.0), "x", -2.10))
		print("COLLIDER_ENHANCE_ANVIL: blocked=", _push_blocked(p, Vector3(1.05, 0.0, 1.80), Vector3(0.0, 0.0, -5.0), "z", 0.65))
		print("COLLIDER_WORK_ANVIL: blocked=", _push_blocked(p, Vector3(-3.25, 0.0, -0.40), Vector3(0.0, 0.0, -5.0), "z", -1.25))
		print("COLLIDER_GRINDSTONE: blocked=", _push_blocked(p, Vector3(-3.45, 0.0, 1.35), Vector3(-5.0, 0.0, 0.0), "x", -4.10))
		print("COLLIDER_INGOTS: blocked=", _push_blocked(p, Vector3(2.90, 0.0, -2.65), Vector3(5.0, 0.0, 0.0), "x_lt", 3.92))

		# Position Kuroha right beside Enhance Dais & Borin for direct scale/outline comparison!
		p.global_position = Vector3(-0.30, 0.0, 0.85)
		p.velocity = Vector3.ZERO

	var shop_modal := _active_scene.get_node_or_null("UILayer/KingdomShopModal") as Control
	if shop_modal != null:
		shop_modal.call(&"open_mode", &"enhance")
		print("ENHANCE_MODAL_CHECK: open=", shop_modal.visible)
		shop_modal.visible = false
	else:
		print("ENHANCE_MODAL_CHECK: open=false (modal missing)")

	if cam != null:
		cam.call(&"snap_to_target")


func _push_blocked(p: CharacterBody3D, start: Vector3, vel: Vector3, axis: String, limit: float) -> bool:
	p.global_position = start
	for _s in range(30):
		p.velocity = vel
		p.move_and_slide()
	if axis == "z":
		return p.global_position.z > limit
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
