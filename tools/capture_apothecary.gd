extends Node

const LOBBY_PATH := "res://stages/kingdom_lobby.tscn"
const INTERIOR_PATH := "res://stages/building_interior.tscn"
const ARTIFACT_DIR := "C:/Users/HERITAGE/.gemini/antigravity/brain/34008e0e-88ad-4812-9534-610d0b613787/"

var _active_scene: Node = null
var _phase: int = 0
var _frames: int = 0
var _vespera: Node3D = null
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
			if e.get("id") == &"apothecary":
				print("ANCHOR_CHECK_EXT: door_pos=", e.get("door_pos"), " return_pos=", e.get("return_pos"))

	if p != null:
		# Stand cleanly near ReturnAnchor sidewalk in front of Apothecary tower door (x=6.2 + 0.45 = 6.65)
		p.global_position = Vector3(6.65, -1.2, 9.25)
		p.velocity = Vector3.ZERO
	if cam != null:
		cam.call(&"snap_to_target")


func _load_interior() -> void:
	if _active_scene != null:
		_active_scene.queue_free()
		_active_scene = null
	GameManager.current_building_id = &"apothecary"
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
		_save_shot("apothecary_exterior_ingame.png")
		_phase = 1
		_frames = 0
		_load_interior()
	elif _phase == 1 and _frames >= 20:
		_verify_interior_and_buy()
		_save_shot("apothecary_interior_ingame.png")
		print("FINAL_CHECK: gold=", PlayerProgress.gold, " mission='", str(PlayerProgress.active_mission.get("title", "")), "'")
		get_tree().quit(0)


func _verify_interior_and_buy() -> void:
	var p := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	var cam := _active_scene.get_node_or_null("HD2DCamera3D") as Camera3D
	var world := _active_scene.get_node_or_null("World")
	var exit_door: Node3D = null
	_vespera = null
	if world != null:
		for ch in world.get_children():
			if ch.get(&"npc_name") == "Vespera":
				_vespera = ch as Node3D
			elif ch.get(&"interaction_mode") == &"exit_building":
				exit_door = ch as Node3D
	_shop_modal = _active_scene.get_node_or_null("UILayer/KingdomShopModal") as Control

	if _vespera != null:
		print("VESPERA_CHECK: found=true pos=", _vespera.position, " sprite_key=", _vespera.get(&"sprite_key"))
	if exit_door != null:
		print("EXIT_ANCHOR_CHECK: pos=", exit_door.position)

	# Walk loop around central cauldron -> test cauldron collision -> interact with Vespera
	var reached: int = 0
	var hit_cauldron: bool = false
	var waypoints: Array[Vector3] = [
		Vector3(1.65, 0.0, 1.45),
		Vector3(2.05, 0.0, -0.35),
		Vector3(1.25, 0.0, -2.05),
		Vector3(-0.35, 0.0, -2.15),
		Vector3(-1.35, 0.0, 0.45),
		Vector3(0.0, 0.0, 2.75),
	]
	if p != null:
		for wp in waypoints:
			if _walk_player_toward(p, wp, 80):
				reached += 1

		# Push directly north toward central cauldron collider (x=0, z=-0.25)
		p.global_position = Vector3(0.0, 0.0, 1.45)
		for _step in range(25):
			p.velocity = Vector3(0.0, 0.0, -5.0)
			p.move_and_slide()
			if p.get_slide_collision_count() > 0:
				hit_cauldron = true
		var cauldron_stop_z: float = p.global_position.z

		# Walk to Vespera and open potion shop modal
		_walk_player_toward(p, Vector3(-1.25, 0.0, 0.25), 60)
		var shop_open: bool = false
		if _vespera != null:
			_vespera.call(&"trigger_interact", p)
			shop_open = (_shop_modal != null and _shop_modal.visible)
			if _shop_modal != null and _shop_modal.visible:
				_shop_modal.visible = false
			p.set(&"is_ui_locked", false)

		# Position Kuroha cleanly inside center-front walkway for overview shot
		p.global_position = Vector3(0.25, 0.0, 2.65)
		p.velocity = Vector3.ZERO
		if cam != null:
			cam.call(&"snap_to_target")

		var gold_before: int = PlayerProgress.gold
		var bought_pot: bool = PlayerProgress.buy_potion(&"health")
		var gold_after: int = PlayerProgress.gold
		print(
			"INTERIOR_CHECK: waypoints=", reached, "/", waypoints.size(),
			" cauldron_col=", hit_cauldron, " stop_z=", snappedf(cauldron_stop_z, 0.01),
			" shop_open=", shop_open,
			" potion_buy=", bought_pot, " gold=", gold_before, "->", gold_after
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
