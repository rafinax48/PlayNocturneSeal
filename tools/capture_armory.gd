extends Node

const LOBBY_PATH := "res://stages/kingdom_lobby.tscn"
const INTERIOR_PATH := "res://stages/building_interior.tscn"
const ARTIFACT_DIR := "C:/Users/HERITAGE/.gemini/antigravity/brain/34008e0e-88ad-4812-9534-610d0b613787/"

var _active_scene: Node = null
var _phase: int = 0
var _frames: int = 0
var _seraphina: Node3D = null
var _shop_modal: Control = null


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
			if e.get("id") == &"armory":
				print("ANCHOR_CHECK_EXT: door_pos=", e.get("door_pos"), " return_pos=", e.get("return_pos"))

	if p != null:
		p.global_position = Vector3(-6.20, -1.2, 9.25)
		p.velocity = Vector3.ZERO
	if cam != null:
		cam.call(&"snap_to_target")


func _load_interior() -> void:
	if _active_scene != null:
		_active_scene.queue_free()
		_active_scene = null
	GameManager.current_building_id = &"armory"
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
		_save_shot("armory_exterior_ingame.png")
		_phase = 1
		_frames = 0
		_load_interior()
	elif _phase == 1 and _frames >= 20:
		_verify_interior_layout()
		_save_shot("armory_interior_ingame.png")
		_test_counter_interaction_and_open_shop()
		_phase = 2
		_frames = 0
	elif _phase == 2 and _frames >= 10:
		_save_shot("armory_shop_modal_ingame.png")
		_test_buy_and_walkability()
		print("FINAL_CHECK: gold=", PlayerProgress.gold, " mission='", str(PlayerProgress.active_mission.get("title", "")), "'")
		get_tree().quit(0)


func _verify_interior_layout() -> void:
	var world := _active_scene.get_node_or_null("World")
	var exit_door: Node3D = null
	_seraphina = null
	if world != null:
		for ch in world.get_children():
			if ch.get(&"npc_name") == "Seraphina":
				_seraphina = ch as Node3D
			elif ch.get(&"interaction_mode") == &"exit_building":
				exit_door = ch as Node3D
	_shop_modal = _active_scene.get_node_or_null("UILayer/KingdomShopModal") as Control
	if _seraphina != null:
		print("SERAPHINA_CHECK: found=true pos=", _seraphina.position, " sprite_key=", _seraphina.get(&"sprite_key"))
	if exit_door != null:
		print("EXIT_ANCHOR_CHECK: pos=", exit_door.position)


func _test_counter_interaction_and_open_shop() -> void:
	var p := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	if p == null or _seraphina == null:
		return
	# Walk straight up central crimson carpet runner to right IN FRONT of the long counter
	_walk_player_toward(p, Vector3(0.0, 0.0, -0.82), 90)
	p.velocity = Vector3.ZERO
	var dist: float = Vector2(p.global_position.x - _seraphina.global_position.x, p.global_position.z - _seraphina.global_position.z).length()
	var can_reach: bool = dist <= 2.65
	_seraphina.call(&"trigger_interact", p)
	var modal_open: bool = _shop_modal != null and _shop_modal.visible
	print("SHOP_OPEN_CHECK: front_counter_pos=", snappedf(p.global_position.z, 0.01), " dist_to_seraphina=", snappedf(dist, 0.02), " in_range=", can_reach, " shop_modal_visible=", modal_open)


func _test_buy_and_walkability() -> void:
	var p := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	if _shop_modal != null and _shop_modal.visible:
		_shop_modal.visible = false
	if p != null:
		p.set(&"is_ui_locked", false)

	# In-memory weapon purchase test (NOCTURNE_NO_SAVE=1 ensures save file is never modified)
	var test_id: StringName = &"eclipse_slash"
	for item in PlayerProgress.WEAPON_SHOP_CATALOG:
		var wid: StringName = item["id"]
		if wid != &"ofuda_barrage" and not PlayerProgress.is_weapon_owned(wid):
			test_id = wid
			break
	var did_temp_sell := false
	if PlayerProgress.is_weapon_owned(test_id):
		did_temp_sell = PlayerProgress.sell_weapon(test_id)
	var gold_before: int = PlayerProgress.gold
	var bought: bool = PlayerProgress.buy_weapon(test_id)
	var gold_after: int = PlayerProgress.gold
	var now_owned: bool = PlayerProgress.is_weapon_owned(test_id)
	print("BUY_TEST_CHECK: env_no_save=", OS.get_environment("NOCTURNE_NO_SAVE"), " weapon=", test_id, " temp_unequip=", did_temp_sell, " gold_before=", gold_before, " gold_after=", gold_after, " bought=", bought, " owned=", now_owned)

	# Walk across elongated floor aisles (left melee bay, right ranged bay & around training dummy)
	var reached: int = 0
	var waypoints: Array[Vector3] = [
		Vector3(-2.45, 0.0, 1.35),
		Vector3(-2.35, 0.0, -1.25),
		Vector3(0.0, 0.0, -0.85),
		Vector3(2.35, 0.0, -1.25),
		Vector3(2.45, 0.0, 1.35),
		Vector3(5.35, 0.0, 0.25),
		Vector3(0.0, 0.0, 2.25),
	]
	if p != null:
		for wp in waypoints:
			if _walk_player_toward(p, wp, 80):
				reached += 1
	print("WALK_CHECK: waypoints=", reached, "/", waypoints.size())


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
