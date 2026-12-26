extends Node

const LOBBY_PATH := "res://stages/kingdom_lobby.tscn"
const INTERIOR_PATH := "res://stages/building_interior.tscn"
const ARTIFACT_DIR := "C:/Users/HERITAGE/.gemini/antigravity/brain/34008e0e-88ad-4812-9534-610d0b613787/"

var _active_scene: Node = null
var _phase: int = 0
var _frames: int = 0
var _otto: Node3D = null
var _dialogue_box: Control = null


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
			if e.get("id") == &"cottage_se":
				print("ANCHOR_CHECK_EXT: door_pos=", e.get("door_pos"), " return_pos=", e.get("return_pos"))

	if p != null:
		# Stand cleanly BESIDE the bakery doorway (door at x=21.68, Kuroha at x=20.38, z=8.85) so door stays completely clear
		p.global_position = Vector3(20.38, -1.2, 8.85)
		p.velocity = Vector3.ZERO
	if cam != null:
		cam.call(&"snap_to_target")


func _load_interior() -> void:
	if _active_scene != null:
		_active_scene.queue_free()
		_active_scene = null
	GameManager.current_building_id = &"cottage_se"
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
		_save_shot("cottage_se_exterior_ingame.png")
		_phase = 1
		_frames = 0
		_load_interior()
	elif _phase == 1 and _frames >= 24:
		_verify_interior_and_dialogue()
		_save_shot("cottage_se_interior_ingame.png")
		print("FINAL_CHECK: gold=", PlayerProgress.gold, " mission='", str(PlayerProgress.active_mission.get("title", "")), "'")
		get_tree().quit(0)


func _verify_interior_and_dialogue() -> void:
	var p := _active_scene.get_node_or_null("World/LobbyPlayer3D") as CharacterBody3D
	var cam := _active_scene.get_node_or_null("HD2DCamera3D") as Camera3D
	var world := _active_scene.get_node_or_null("World")
	var exit_door: Node3D = null
	_otto = null
	if world != null:
		for ch in world.get_children():
			if ch.get(&"npc_name") == "Otto":
				_otto = ch as Node3D
			elif ch.get(&"interaction_mode") == &"exit_building":
				exit_door = ch as Node3D
	_dialogue_box = _active_scene.get_node_or_null("UILayer/DialogueBox") as Control

	if _otto != null:
		print("OTTO_CHECK: found=true pos=", _otto.position, " sprite_key=", _otto.get(&"sprite_key"))
	if exit_door != null:
		print("EXIT_ANCHOR_CHECK: pos=", exit_door.position)

	var reached: int = 0
	var hit_counter: bool = false
	var waypoints: Array[Vector3] = [
		Vector3(-0.35, 0.0, 2.05),
		Vector3(-1.85, 0.0, 1.45),
		Vector3(-2.15, 0.0, -0.35),
		Vector3(-0.15, 0.0, -0.35),
		Vector3(2.35, 0.0, -0.35),
		Vector3(-1.35, 0.0, -0.35),
		Vector3(-1.35, 0.0, 2.25),
	]
	if p != null:
		for wp in waypoints:
			if _walk_player_toward(p, wp, 80):
				reached += 1

		# Push directly north toward bread showcase collider (z = 0.90)
		p.global_position = Vector3(0.45, 0.0, 2.10)
		for _step in range(25):
			p.velocity = Vector3(0.0, 0.0, -5.0)
			p.move_and_slide()
			if p.get_slide_collision_count() > 0:
				hit_counter = true
		var counter_stop_z: float = p.global_position.z

		# Interact with Otto to verify baker_otto dialogue opens cleanly
		p.global_position = Vector3(0.95, 0.0, 2.05)
		p.velocity = Vector3.ZERO
		var dlg_open: bool = false
		var dlg_speaker: String = ""
		var dlg_line: String = ""
		if _otto != null:
			_otto.call(&"trigger_interact", p)
			dlg_open = (_dialogue_box != null and _dialogue_box.visible)
			if _dialogue_box != null:
				var sp_lbl := _dialogue_box.get_node_or_null("BottomCenter/Panel/Margin/VBox/SpeakerLabel") as Label
				var ln_lbl := _dialogue_box.get_node_or_null("BottomCenter/Panel/Margin/VBox/TextLabel") as RichTextLabel
				if sp_lbl != null:
					dlg_speaker = sp_lbl.text
				if ln_lbl != null:
					dlg_line = ln_lbl.text.substr(0, 60)
				_dialogue_box.visible = false
			p.set(&"is_ui_locked", false)

		# Position Kuroha cleanly in front-left shop zone for screenshot
		p.global_position = Vector3(-1.35, 0.0, 2.25)
		p.velocity = Vector3.ZERO
		if cam != null:
			cam.call(&"snap_to_target")

		print(
			"INTERIOR_CHECK: waypoints=", reached, "/", waypoints.size(),
			" counter_col=", hit_counter, " stop_z=", snappedf(counter_stop_z, 0.01),
			" dialogue_open=", dlg_open, " speaker='", dlg_speaker, "' line='", dlg_line, "'"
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
