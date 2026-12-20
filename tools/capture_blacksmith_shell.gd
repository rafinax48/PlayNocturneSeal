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
			var ext_lights: int = _count_omnilights(bs_ext)
			print("EXT_OMNILIGHT_COUNT: ", ext_lights, " (budget <= 2)")

	if p != null:
		# Stand cleanly beside the Dutch door (blacksmith center x=-13.4, door x=-14.55)
		p.global_position = Vector3(-15.75, 0.0, -10.55)
		p.velocity = Vector3.ZERO
	if cam != null:
		cam.call(&"snap_to_target")
		var chimney_top := Vector3(-13.4 + 1.85, 5.22, -12.6 - 3.05)
		var sp: Vector2 = cam.unproject_position(chimney_top)
		print("CHIMNEY_PROJECTION: world=", chimney_top, " screen=", sp, " vp=", get_viewport().get_visible_rect().size, " behind=", cam.is_position_behind(chimney_top))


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
		_save_shot("blacksmith_shell_exterior_ingame.png")
		_phase = 1
		_frames = 0
		_load_interior()
	elif _phase == 1 and _frames >= 24:
		_verify_interior_shell()
		_save_shot("blacksmith_shell_interior_ingame.png")
		print("FINAL_CHECK: gold=", PlayerProgress.gold, " mission='", str(PlayerProgress.active_mission.get("title", "")), "'")
		get_tree().quit(0)


func _verify_interior_shell() -> void:
	var p := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	var cam := _active_scene.get_node_or_null("HD2DCamera3D") as Camera3D
	var world := _active_scene.get_node_or_null("World")
	var bs_int := _active_scene.find_child("BlacksmithInterior", true, false)
	if bs_int != null:
		var int_lights: int = _count_omnilights(bs_int)
		var shadow_lights: int = _count_shadow_omnilights(bs_int)
		print("OMNILIGHT_COUNT: ", int_lights, " (budget <= 3) shadow_enabled=", shadow_lights)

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
	if cam != null:
		var hood_top := Vector3(-0.55, 3.05, -3.60)
		print("HOOD_TOP_PROJECTION: screen=", cam.unproject_position(hood_top), " vp=", get_viewport().get_visible_rect().size)

	if p != null:
		var reached: int = 0
		var waypoints: Array[Vector3] = [
			Vector3(3.2, 0.0, 2.2),
			Vector3(3.2, 0.0, -0.8),
			Vector3(1.15, 0.0, -1.65),
			Vector3(-3.2, 0.0, -1.4),
			Vector3(-3.2, 0.0, 2.0),
			Vector3(-0.55, 0.0, 2.65),
		]
		for wp in waypoints:
			if _walk_player_toward(p, wp, 90):
				reached += 1

		# Push directly toward rear Forge Hearth collider (x = -0.55, z = -3.50 + 0.02 + 0.58 = -2.90)
		p.global_position = Vector3(-0.55, 0.0, -1.60)
		for _step in range(30):
			p.velocity = Vector3(0.0, 0.0, -5.0)
			p.move_and_slide()
		print("HEARTH_COLLIDER_CHECK: end_pos=", p.global_position, " blocked=", (p.global_position.z > -2.85))

		p.global_position = Vector3(-0.55, 0.0, 2.65)
		p.velocity = Vector3.ZERO
		print("WALK_CHECK: reached=", reached, "/", waypoints.size())

	var shop_modal := _active_scene.get_node_or_null("UILayer/KingdomShopModal") as Control
	if shop_modal != null:
		shop_modal.call(&"open_mode", &"enhance")
		print("ENHANCE_MODAL_CHECK: open=", shop_modal.visible)
		shop_modal.visible = false
	else:
		print("ENHANCE_MODAL_CHECK: open=false (modal missing)")

	if cam != null:
		cam.call(&"snap_to_target")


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
