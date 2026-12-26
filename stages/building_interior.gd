extends Node3D

const LOBBY_BGM_PATH := "res://assets/audio/bgm/kingdom_lobby.wav"
const NPC_SCENE := "res://entities/npcs/kingdom_npc_3d.tscn"
const PerfOpt := preload("res://scenes/buildings/_shared/building_perf_optimizer.gd")

const WOOD_ALBEDO := "res://assets/textures/hd2d/wood_planks_albedo.png"
const STONE_ALBEDO := "res://assets/textures/hd2d/shrine_stone_albedo.png"
const STONE_NORMAL := "res://assets/textures/hd2d/shrine_stone_normal.png"
const CASTLE_ALBEDO := "res://assets/textures/hd2d/castle_stone_albedo.png"
const CASTLE_NORMAL := "res://assets/textures/hd2d/castle_stone_normal.png"
const PROP_BARRELS := "res://assets/textures/hd2d/props/prop_barrels.png"
const PROP_STALL := "res://assets/textures/hd2d/props/prop_stall.png"
const PROP_TREE := "res://assets/textures/hd2d/props/prop_night_tree.png"
const SOFT_GLOW := "res://assets/textures/hd2d/soft_glow.png"

const BUILDING_DEFS := {
	&"blacksmith": {
		"title": "BLACKSMITH FORGE · TOKO ENHANCE",
		"w": 14,
		"h": 10,
		"counter": true,
		"npc": {"name": "Borin", "role": "Toko Enhance", "sprite": &"borin_blacksmith", "mode": &"enhance", "accent": Color(1.0, 0.65, 0.34, 1.0)},
	},
	&"guild_hall": {
		"title": "ADVENTURER'S GUILD HALL · MISI KERAJAAN",
		"w": 18,
		"h": 12,
		"counter": true,
		"npc": {"name": "Aldric", "role": "Guildmaster", "sprite": &"guildmaster", "mode": &"guild", "accent": Color(0.84, 0.52, 1.0, 1.0)},
	},
	&"armory": {
		"title": "ROYAL ARMORY · TOKO SENJATA",
		"w": 14,
		"h": 10,
		"counter": true,
		"npc": {"name": "Seraphina", "role": "Toko Senjata", "sprite": &"armorer_seraphina", "mode": &"weapons", "accent": Color(0.98, 0.82, 0.38, 1.0)},
	},
	&"apothecary": {
		"title": "ALCHEMIST APOTHECARY · TOKO RAMUAN",
		"w": 14,
		"h": 10,
		"counter": true,
		"npc": {"name": "Vespera", "role": "Toko Ramuan", "sprite": &"alchemist_vespera", "mode": &"potions", "accent": Color(0.42, 0.94, 0.78, 1.0)},
	},
	&"tavern": {
		"title": "THE MOONLIT TANKARD · TAVERN",
		"w": 18,
		"h": 12,
		"counter": true,
		"npc": {"name": "Bram", "role": "Innkeeper", "sprite": &"innkeeper_bram", "mode": &"dialogue", "dialogue_id": "tavern_keeper", "accent": Color(0.98, 0.74, 0.44, 1.0)},
		"extra_npcs": [
			{"name": "Hana", "role": "Pelayan Bir", "sprite": &"tavern_server", "mode": &"dialogue", "dialogue_id": "tavern_server", "accent": Color(0.98, 0.80, 0.48, 1.0), "pos": Vector3(1.85, 0.0, 3.25)},
		],
	},
	&"library": {
		"title": "ROYAL LIBRARY & ARCHIVE",
		"w": 18,
		"h": 12,
		"counter": false,
		"npc": {"name": "Aurelia", "role": "Royal Librarian", "sprite": &"librarian_aurelia", "mode": &"dialogue", "dialogue_id": "librarian", "accent": Color(0.56, 0.88, 0.72, 1.0)},
	},
	&"noble_manor": {
		"title": "NOBLE MANOR HOUSE",
		"w": 16,
		"h": 11,
		"counter": false,
		"npc": {"name": "Lord Valerian", "role": "Royal Nobleman", "sprite": &"lord_valerian", "mode": &"dialogue", "dialogue_id": "noble_lord", "accent": Color(0.92, 0.78, 0.44, 1.0)},
	},
	&"market_hall": {
		"title": "NIGHT MARKET HALL",
		"w": 16,
		"h": 11,
		"counter": true,
		"npc": {"name": "Pip", "role": "Market Merchant", "sprite": &"merchant_pip", "mode": &"dialogue", "dialogue_id": "market_vendor", "accent": Color(0.68, 0.92, 0.56, 1.0)},
	},
	&"house_sw": {
		"title": "RUMAH PENGRAJIN MIRA",
		"w": 14,
		"h": 10,
		"counter": false,
		"npc": {"name": "Mira", "role": "Artisan", "sprite": &"artisan_mira", "mode": &"dialogue", "dialogue_id": "merchant_house", "accent": Color(0.94, 0.78, 0.86, 1.0)},
	},
	&"house_se": {
		"title": "RUMAH KSATRIA SIR ROWAN",
		"w": 14,
		"h": 10,
		"counter": false,
		"npc": {"name": "Sir Rowan", "role": "Retired Knight", "sprite": &"knight_rowan", "mode": &"dialogue", "dialogue_id": "retired_knight", "accent": Color(0.76, 0.86, 0.98, 1.0)},
	},
	&"cottage_sw": {
		"title": "PONDOK BOTANI NONA",
		"w": 14,
		"h": 10,
		"counter": false,
		"npc": {"name": "Nona", "role": "Night Botanist", "sprite": &"botanist_nona", "mode": &"dialogue", "dialogue_id": "herbalist_nona", "accent": Color(0.56, 0.95, 0.74, 1.0)},
	},
	&"cottage_se": {
		"title": "TOKO ROTI MALAM OTTO",
		"w": 14,
		"h": 10,
		"counter": true,
		"npc": {"name": "Otto", "role": "Midnight Baker", "sprite": &"baker_otto", "mode": &"dialogue", "dialogue_id": "baker_otto", "accent": Color(0.98, 0.82, 0.52, 1.0)},
	},
}

@onready var key_light: DirectionalLight3D = $KeyLight
@onready var room_root: Node3D = $RoomRoot
@onready var world: Node3D = $World
@onready var lobby_player: CharacterBody3D = $World/LobbyPlayer3D
@onready var hd2d_camera: Camera3D = $HD2DCamera3D
@onready var lobby_hud: Control = $UILayer/LobbyHUD
@onready var dialogue_box: Control = $UILayer/DialogueBox
@onready var guild_card_modal: Control = $UILayer/GuildCardModal
@onready var shop_modal: Control = $UILayer/KingdomShopModal
@onready var fade_rect: ColorRect = $UILayer/FadeRect

var _is_transitioning: bool = false
var _tex_cache: Dictionary = {}
var _light_count: int = 0
var _min_walk: Vector2 = Vector2(-5.2, -3.5)
var _max_walk: Vector2 = Vector2(5.2, 3.7)
var _sconce_flames: Array[Dictionary] = []
var _dust_motes: Array[Dictionary] = []
var _time_elapsed: float = 0.0


func _ready() -> void:
	GameManager.set_state(GameManager.GameState.LOBBY)
	AudioManager.play_music(LOBBY_BGM_PATH, 0.8)

	if key_light != null:
		key_light.rotation_degrees = Vector3(-44.0, -32.0, 0.0)

	var b_id: StringName = GameManager.current_building_id
	if not BUILDING_DEFS.has(b_id):
		b_id = &"blacksmith"

	var def: Dictionary = BUILDING_DEFS[b_id] as Dictionary
	var w_tiles: int = int(def.get("w", 14))
	var h_tiles: int = int(def.get("h", 10))
	var has_counter: bool = bool(def.get("counter", false))
	var npc_def: Dictionary = def["npc"] as Dictionary
	var extra_npcs: Array = def.get("extra_npcs", []) as Array
	var accent: Color = npc_def.get("accent", Color(0.95, 0.8, 0.45, 1.0)) as Color

	lobby_hud.call(&"set_location_title", str(def.get("title", "ROYAL INTERIOR")))

	var half_d: float = (float(h_tiles) * 0.85) * 0.5
	var half_w: float = (float(w_tiles) * 0.85) * 0.5
	var custom_int_path: String = "res://scenes/buildings/%s/interior.tscn" % str(b_id)
	if ResourceLoader.exists(custom_int_path):
		var int_packed := load(custom_int_path) as PackedScene
		if int_packed != null:
			var int_inst := int_packed.instantiate() as Node3D
			room_root.add_child(int_inst)
			PerfOpt.disable_micro_mesh_shadows(int_inst)
			PerfOpt.merge_static_meshes(int_inst, "MergedInt_" + str(b_id))
			_apply_custom_interior_anchors(int_inst, half_w, half_d, has_counter, npc_def, extra_npcs)
		else:
			_build_interior_3d(b_id, w_tiles, h_tiles, has_counter, accent)
			_spawn_npc_and_exit(w_tiles, h_tiles, has_counter, npc_def, extra_npcs)
			lobby_player.global_position = Vector3(0.0, 0.0, half_d - 1.35)
	else:
		_build_interior_3d(b_id, w_tiles, h_tiles, has_counter, accent)
		_spawn_npc_and_exit(w_tiles, h_tiles, has_counter, npc_def, extra_npcs)
		lobby_player.global_position = Vector3(0.0, 0.0, half_d - 1.35)

	if hd2d_camera != null:
		var cam_min := Vector2(-maxf(1.2, half_w - 4.0), -maxf(1.0, half_d - 2.8))
		var cam_max := Vector2(maxf(1.2, half_w - 4.0), maxf(1.0, half_d - 2.4))
		var cam_off := Vector3(0.0, 7.8, 12.6)
		var look_off := Vector3(0.0, 0.85, -0.45)
		var custom_int := room_root.get_child(0) if room_root.get_child_count() > 0 else null
		if custom_int != null:
			var cam_cfg := custom_int.get_node_or_null("CameraConfig")
			if cam_cfg != null:
				if cam_cfg.has_meta(&"min_cam"):
					cam_min = cam_cfg.get_meta(&"min_cam") as Vector2
				if cam_cfg.has_meta(&"max_cam"):
					cam_max = cam_cfg.get_meta(&"max_cam") as Vector2
				if cam_cfg.has_meta(&"camera_offset"):
					cam_off = cam_cfg.get_meta(&"camera_offset") as Vector3
				if cam_cfg.has_meta(&"look_offset"):
					look_off = cam_cfg.get_meta(&"look_offset") as Vector3
		hd2d_camera.set(&"camera_offset", cam_off)
		hd2d_camera.set(&"look_offset", look_off)
		hd2d_camera.call(&"set_bounds", cam_min, cam_max)
		hd2d_camera.call(&"snap_to_target")

	lobby_hud.connect(&"guild_card_requested", Callable(self, &"_open_guild_card"))
	dialogue_box.connect(&"dialogue_closed", Callable(self, &"_unlock_player"))
	guild_card_modal.connect(&"closed", Callable(self, &"_unlock_player"))
	shop_modal.connect(&"closed", Callable(self, &"_unlock_player"))

	fade_rect.visible = true
	fade_rect.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(fade_rect, "modulate:a", 0.0, 0.16)
	tw.tween_callback(func() -> void: fade_rect.visible = false)


func _process(delta: float) -> void:
	_time_elapsed += delta
	for entry in _sconce_flames:
		var node := entry["node"] as Node3D
		var phase: float = float(entry["phase"])
		var base_scale: float = float(entry["scale"])
		var flicker: float = 1.0 + 0.09 * sin(_time_elapsed * 6.8 + phase) + 0.05 * cos(_time_elapsed * 11.4 + phase * 1.7)
		node.scale = Vector3.ONE * (base_scale * flicker)

	for mote in _dust_motes:
		var m_node := mote["node"] as Node3D
		var base_pos := mote["base"] as Vector3
		var phase: float = float(mote["phase"])
		m_node.position = base_pos + Vector3(
			sin(_time_elapsed * 0.65 + phase) * 0.24,
			sin(_time_elapsed * 0.95 + phase * 1.3) * 0.18,
			cos(_time_elapsed * 0.55 + phase * 0.8) * 0.20
		)


func _physics_process(_delta: float) -> void:
	if lobby_player == null:
		return
	var pos := lobby_player.global_position
	var cx: float = clampf(pos.x, _min_walk.x, _max_walk.x)
	var cz: float = clampf(pos.z, _min_walk.y, _max_walk.y)
	if not is_equal_approx(cx, pos.x) or not is_equal_approx(cz, pos.z) or absf(pos.y) > 0.02:
		lobby_player.global_position = Vector3(cx, 0.0, cz)
		lobby_player.velocity.y = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if GameManager.state != GameManager.GameState.LOBBY or _is_transitioning:
		return
	if event.is_action_pressed(&"guild_card") and not dialogue_box.visible and not shop_modal.visible:
		if not guild_card_modal.visible:
			_open_guild_card()
			get_viewport().set_input_as_handled()


func _on_npc_interacted(npc: Node3D) -> void:
	if _is_transitioning or dialogue_box.visible or shop_modal.visible or guild_card_modal.visible:
		return

	var mode: StringName = npc.get(&"interaction_mode")
	if mode == &"exit_building":
		_is_transitioning = true
		lobby_player.set(&"is_ui_locked", true)
		fade_rect.visible = true
		fade_rect.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(fade_rect, "modulate:a", 1.0, 0.15)
		tw.tween_callback(func() -> void: GameManager.exit_building_to_lobby())
		return

	lobby_player.set(&"is_ui_locked", true)
	if mode == &"dialogue":
		var dlg_id: String = str(npc.get(&"dialogue_id"))
		dialogue_box.call(&"start_dialogue", dlg_id)
	else:
		shop_modal.call(&"open_mode", mode)


func _open_guild_card() -> void:
	if dialogue_box.visible or shop_modal.visible:
		return
	lobby_player.set(&"is_ui_locked", true)
	guild_card_modal.call(&"open_card")


func _unlock_player() -> void:
	lobby_player.set(&"is_ui_locked", false)


func _apply_custom_interior_anchors(int_inst: Node3D, half_w: float, half_d: float, has_counter: bool, npc_def: Dictionary, extra_npcs: Array = []) -> void:
	_min_walk = Vector2(-half_w + 0.65, -half_d + 0.82)
	_max_walk = Vector2(half_w - 0.65, half_d - 0.55)

	var bounds_node := int_inst.get_node_or_null("WalkBounds") as Node
	if bounds_node != null:
		if bounds_node.has_meta(&"min_xz"):
			_min_walk = bounds_node.get_meta(&"min_xz") as Vector2
		if bounds_node.has_meta(&"max_xz"):
			_max_walk = bounds_node.get_meta(&"max_xz") as Vector2

	var spawn_node := int_inst.get_node_or_null("PlayerSpawn") as Node3D
	lobby_player.global_position = spawn_node.global_position if spawn_node != null else Vector3(0.0, 0.0, half_d - 1.35)

	var npc_scene := load(NPC_SCENE) as PackedScene
	if npc_scene == null:
		return

	var npc := npc_scene.instantiate() as Node3D
	var npc_anchor := int_inst.get_node_or_null("NPCAnchor") as Node3D
	npc.position = npc_anchor.global_position if npc_anchor != null else Vector3(0.0, 0.0, -half_d + (1.85 if has_counter else 2.2))
	npc.set(&"npc_name", str(npc_def.get("name", "Resident")))
	npc.set(&"npc_role", str(npc_def.get("role", "NPC")))
	npc.set(&"sprite_key", npc_def.get("sprite", &"town_bard"))
	npc.set(&"interaction_mode", npc_def.get("mode", &"dialogue"))
	npc.set(&"dialogue_id", str(npc_def.get("dialogue_id", "")))
	npc.set(&"accent_color", npc_def.get("accent", Color.WHITE))
	world.add_child(npc)
	npc.connect(&"interacted", Callable(self, &"_on_npc_interacted"))
	_spawn_extra_npcs(npc_scene, extra_npcs)

	var exit_door := npc_scene.instantiate() as Node3D
	var exit_anchor := int_inst.get_node_or_null("ExitAnchor") as Node3D
	exit_door.position = exit_anchor.global_position if exit_anchor != null else Vector3(0.0, 0.0, half_d - 0.28)
	exit_door.set(&"npc_name", "Pintu Keluar")
	exit_door.set(&"npc_role", "Kembali ke Kota")
	exit_door.set(&"is_door", true)
	exit_door.set(&"interaction_mode", &"exit_building")
	exit_door.set(&"door_prompt_text", "[E] Keluar")
	exit_door.set(&"accent_color", Color(0.98, 0.84, 0.42, 1.0))
	world.add_child(exit_door)
	exit_door.connect(&"interacted", Callable(self, &"_on_npc_interacted"))


func _spawn_npc_and_exit(w_tiles: int, h_tiles: int, has_counter: bool, npc_def: Dictionary, extra_npcs: Array = []) -> void:
	var npc_scene := load(NPC_SCENE) as PackedScene
	if npc_scene == null:
		return

	var half_d: float = (float(h_tiles) * 0.85) * 0.5

	var npc := npc_scene.instantiate() as Node3D
	var npc_z: float = -half_d + (1.85 if has_counter else 2.2)
	npc.position = Vector3(0.0, 0.0, npc_z)
	npc.set(&"npc_name", str(npc_def.get("name", "Resident")))
	npc.set(&"npc_role", str(npc_def.get("role", "NPC")))
	npc.set(&"sprite_key", npc_def.get("sprite", &"town_bard"))
	npc.set(&"interaction_mode", npc_def.get("mode", &"dialogue"))
	npc.set(&"dialogue_id", str(npc_def.get("dialogue_id", "")))
	npc.set(&"accent_color", npc_def.get("accent", Color.WHITE))
	world.add_child(npc)
	npc.connect(&"interacted", Callable(self, &"_on_npc_interacted"))
	_spawn_extra_npcs(npc_scene, extra_npcs)

	var exit_door := npc_scene.instantiate() as Node3D
	exit_door.position = Vector3(0.0, 0.0, half_d - 0.28)
	exit_door.set(&"npc_name", "Pintu Keluar")
	exit_door.set(&"npc_role", "Kembali ke Kota")
	exit_door.set(&"is_door", true)
	exit_door.set(&"interaction_mode", &"exit_building")
	exit_door.set(&"door_prompt_text", "[E] Keluar")
	exit_door.set(&"accent_color", Color(0.98, 0.84, 0.42, 1.0))
	world.add_child(exit_door)
	exit_door.connect(&"interacted", Callable(self, &"_on_npc_interacted"))


func _spawn_extra_npcs(npc_scene: PackedScene, extra_npcs: Array) -> void:
	for entry_var in extra_npcs:
		var edef := entry_var as Dictionary
		var enpc := npc_scene.instantiate() as Node3D
		enpc.position = edef.get("pos", Vector3(1.8, 0.0, 2.8)) as Vector3
		enpc.set(&"npc_name", str(edef.get("name", "Resident")))
		enpc.set(&"npc_role", str(edef.get("role", "NPC")))
		enpc.set(&"sprite_key", edef.get("sprite", &"town_bard"))
		enpc.set(&"interaction_mode", edef.get("mode", &"dialogue"))
		enpc.set(&"dialogue_id", str(edef.get("dialogue_id", "")))
		enpc.set(&"accent_color", edef.get("accent", Color.WHITE))
		world.add_child(enpc)
		enpc.connect(&"interacted", Callable(self, &"_on_npc_interacted"))


func _build_interior_3d(b_id: StringName, w_tiles: int, h_tiles: int, has_counter: bool, accent: Color) -> void:
	var room_w: float = float(w_tiles) * 0.85
	var room_d: float = float(h_tiles) * 0.85
	var half_w: float = room_w * 0.5
	var half_d: float = room_d * 0.5

	_min_walk = Vector2(-half_w + 0.65, -half_d + 0.82)
	_max_walk = Vector2(half_w - 0.65, half_d - 0.55)

	var is_stone_floor: bool = (b_id == &"blacksmith" or b_id == &"armory")
	var floor_tex: String = STONE_ALBEDO if is_stone_floor else WOOD_ALBEDO
	var floor_norm: String = STONE_NORMAL if is_stone_floor else ""
	var floor_tint: Color = Color(0.32, 0.30, 0.36, 1.0) if is_stone_floor else Color(0.46, 0.34, 0.25, 1.0)
	var floor_mat := _make_mat(floor_tex, floor_norm, floor_tint, 0.84, 0.04, Vector2(room_w * 0.35, room_d * 0.35))

	# Outer diorama stone base apron so cutaway room rests cleanly on a stage plinth
	var plinth_mat := _make_mat(CASTLE_ALBEDO, CASTLE_NORMAL, Color(0.12, 0.11, 0.16, 1.0), 0.92, 0.0, Vector2(3.0, 2.5))
	_add_box(room_root, Vector3(0.0, -0.36, 0.0), Vector3(room_w + 2.2, 0.68, room_d + 1.9), plinth_mat)

	# Main interior floor
	_add_box(room_root, Vector3(0.0, -0.1, 0.0), Vector3(room_w, 0.2, room_d), floor_mat)

	# Center rug with accented trim border
	var rug_w: float = clampf(room_w * 0.42, 3.6, 5.4)
	var rug_d: float = clampf(room_d * 0.32, 2.4, 3.4)
	var rug_trim_mat := _make_mat("", "", Color(0.86, 0.72, 0.36, 1.0), 0.65, 0.2, Vector2.ONE)
	var rug_body_mat := _make_mat("", "", accent.darkened(0.56), 0.9, 0.0, Vector2.ONE)
	_add_box(room_root, Vector3(0.0, 0.012, 0.25), Vector3(rug_w + 0.24, 0.024, rug_d + 0.24), rug_trim_mat)
	_add_box(room_root, Vector3(0.0, 0.022, 0.25), Vector3(rug_w, 0.024, rug_d), rug_body_mat)

	# Perimeter walls + airtight 4-side colliders (including South behind ExitDoor!)
	_build_cutaway_walls(room_w, room_d, half_w, half_d, accent)

	# Moonlit north windows + banners + wall sconces
	_build_north_wall_details(b_id, room_w, half_w, half_d, accent)

	# South exit threshold doorway & golden mat
	_build_south_exit_portal(room_w, half_d, accent)

	# Counter for shops/guild/tavern/market/bakery
	if has_counter:
		_build_shop_counter(0.0, -half_d + 2.72, clampf(room_w * 0.42, 3.8, 5.4), accent)

	# Building-specific 3D interior props & furniture
	_build_themed_furniture(b_id, half_w, half_d, accent)

	# Subtle warm floating dust motes
	_spawn_dust_motes(half_w, half_d, accent)


func _build_cutaway_walls(room_w: float, room_d: float, half_w: float, half_d: float, accent: Color) -> void:
	var stone_wall_mat := _make_mat(CASTLE_ALBEDO, CASTLE_NORMAL, Color(0.28, 0.25, 0.34, 1.0), 0.88, 0.02, Vector2(room_w * 0.32, 1.4))
	var wainscot_mat := _make_mat(WOOD_ALBEDO, "", Color(0.32, 0.21, 0.14, 1.0), 0.82, 0.05, Vector2(room_w * 0.3, 0.6))
	var timber_mat := _make_mat(WOOD_ALBEDO, "", Color(0.22, 0.14, 0.10, 1.0), 0.85, 0.04, Vector2(1.0, 1.5))

	# North back wall (full cutaway backdrop, 3.3m tall)
	_add_box(room_root, Vector3(0.0, 1.65, -half_d - 0.22), Vector3(room_w + 0.88, 3.3, 0.44), stone_wall_mat)
	_add_box(room_root, Vector3(0.0, 0.48, -half_d - 0.01), Vector3(room_w + 0.1, 0.96, 0.08), wainscot_mat)
	_add_box(room_root, Vector3(0.0, 3.34, -half_d - 0.16), Vector3(room_w + 1.04, 0.22, 0.60), timber_mat)

	# West & East side walls (3.1m tall cutaway)
	_add_box(room_root, Vector3(-half_w - 0.22, 1.55, 0.0), Vector3(0.44, 3.1, room_d + 0.44), stone_wall_mat)
	_add_box(room_root, Vector3(half_w + 0.22, 1.55, 0.0), Vector3(0.44, 3.1, room_d + 0.44), stone_wall_mat)
	_add_box(room_root, Vector3(-half_w - 0.01, 0.45, 0.0), Vector3(0.08, 0.90, room_d), wainscot_mat)
	_add_box(room_root, Vector3(half_w + 0.01, 0.45, 0.0), Vector3(0.08, 0.90, room_d), wainscot_mat)

	# Timber pillars along corners & north wall
	var pillar_xs: Array[float] = [-half_w, -half_w * 0.48, half_w * 0.48, half_w]
	for px in pillar_xs:
		_add_box(room_root, Vector3(px, 1.65, -half_d - 0.04), Vector3(0.28, 3.3, 0.28), timber_mat)
	_add_box(room_root, Vector3(-half_w, 1.55, half_d), Vector3(0.32, 3.1, 0.32), timber_mat)
	_add_box(room_root, Vector3(half_w, 1.55, half_d), Vector3(0.32, 3.1, 0.32), timber_mat)

	# Low cutaway front wainscot walls flanking the South doorway (so camera view stays clear)
	var wing_w: float = (room_w - 2.2) * 0.5
	if wing_w > 0.2:
		var wing_x: float = 1.1 + wing_w * 0.5
		_add_box(room_root, Vector3(-wing_x, 0.22, half_d + 0.18), Vector3(wing_w, 0.44, 0.36), wainscot_mat)
		_add_box(room_root, Vector3(wing_x, 0.22, half_d + 0.18), Vector3(wing_w, 0.44, 0.36), wainscot_mat)
		_add_box(room_root, Vector3(-wing_x, 0.46, half_d + 0.18), Vector3(wing_w + 0.1, 0.08, 0.44), timber_mat)
		_add_box(room_root, Vector3(wing_x, 0.46, half_d + 0.18), Vector3(wing_w + 0.1, 0.08, 0.44), timber_mat)

	# Airtight 4-side physics colliders (prevents walking out of ANY edge or through exit doorway)
	_add_collider(room_root, Vector3(0.0, 1.5, -half_d - 0.4), Vector3(room_w + 1.6, 3.2, 0.8))
	_add_collider(room_root, Vector3(0.0, 1.5, half_d + 0.4), Vector3(room_w + 1.6, 3.2, 0.8))
	_add_collider(room_root, Vector3(-half_w - 0.4, 1.5, 0.0), Vector3(0.8, 3.2, room_d + 1.6))
	_add_collider(room_root, Vector3(half_w + 0.4, 1.5, 0.0), Vector3(0.8, 3.2, room_d + 1.6))

	# Side sconce lights (max 2 here, leaving 2 slots for room hearth/forge/chandeliers)
	_add_sconce(Vector3(-half_w + 0.12, 1.75, 0.0), 1.0, Color(1.0, 0.72, 0.38, 1.0), true)
	_add_sconce(Vector3(half_w - 0.12, 1.75, 0.0), -1.0, accent.lerp(Color(1.0, 0.74, 0.4, 1.0), 0.55), true)


func _build_north_wall_details(b_id: StringName, room_w: float, half_w: float, half_d: float, accent: Color) -> void:
	var frame_mat := _make_mat(WOOD_ALBEDO, "", Color(0.20, 0.13, 0.09, 1.0), 0.8, 0.05, Vector2(1.0, 1.0))
	var glass_mat := _make_mat("", "", Color(0.14, 0.20, 0.38, 1.0), 0.15, 0.0, Vector2.ONE, Color(0.32, 0.45, 0.82, 1.0), 1.35)

	# Three arched/mullioned moonlit windows along the back wall (or 2 flanking the blacksmith forge chimney)
	var win_xs: Array[float] = [-half_w * 0.58, 0.0, half_w * 0.58]
	if b_id == &"guild_hall" or b_id == &"blacksmith":
		win_xs = [-half_w * 0.62, half_w * 0.62]

	for wx in win_xs:
		_add_box(room_root, Vector3(wx, 1.98, -half_d - 0.01), Vector3(1.16, 1.36, 0.14), frame_mat)
		_add_box(room_root, Vector3(wx, 1.98, -half_d + 0.02), Vector3(0.92, 1.12, 0.06), glass_mat)
		_add_box(room_root, Vector3(wx, 1.98, -half_d + 0.05), Vector3(0.06, 1.12, 0.04), frame_mat)
		_add_box(room_root, Vector3(wx, 1.98, -half_d + 0.05), Vector3(0.92, 0.06, 0.04), frame_mat)

	# Decorative tapestry banners in building accent color
	var banner_mat := _make_mat("", "", accent.darkened(0.28), 0.88, 0.05, Vector2.ONE)
	var trim_mat := _make_mat("", "", Color(0.92, 0.78, 0.36, 1.0), 0.45, 0.35, Vector2.ONE)
	var banner_xs: Array[float] = [-half_w * 0.30, half_w * 0.30]
	if room_w < 12.5:
		banner_xs = [-half_w * 0.28, half_w * 0.28]
	for bx in banner_xs:
		_add_box(room_root, Vector3(bx, 1.92, -half_d + 0.03), Vector3(0.68, 1.25, 0.04), banner_mat)
		_add_box(room_root, Vector3(bx, 2.54, -half_d + 0.05), Vector3(0.82, 0.08, 0.06), trim_mat)


func _build_south_exit_portal(_room_w: float, half_d: float, accent: Color) -> void:
	var door_frame_mat := _make_mat(WOOD_ALBEDO, "", Color(0.24, 0.15, 0.10, 1.0), 0.82, 0.05, Vector2.ONE)
	var mat_gold := _make_mat("", "", Color(0.96, 0.82, 0.38, 1.0), 0.55, 0.25, Vector2.ONE, Color(0.82, 0.65, 0.22, 1.0), 0.35)
	var mat_inner := _make_mat("", "", Color(0.26, 0.14, 0.22, 1.0), 0.88, 0.0, Vector2.ONE)

	# Short cutaway doorway jambs + threshold beam so camera sightline isn't blocked
	_add_box(room_root, Vector3(-1.08, 0.55, half_d + 0.14), Vector3(0.24, 1.1, 0.40), door_frame_mat)
	_add_box(room_root, Vector3(1.08, 0.55, half_d + 0.14), Vector3(0.24, 1.1, 0.40), door_frame_mat)
	_add_box(room_root, Vector3(0.0, 0.02, half_d + 0.12), Vector3(2.2, 0.05, 0.42), door_frame_mat)

	# Glowing welcome / exit doormat inside the threshold
	_add_box(room_root, Vector3(0.0, 0.015, half_d - 0.36), Vector3(1.65, 0.024, 0.78), mat_gold)
	_add_box(room_root, Vector3(0.0, 0.025, half_d - 0.36), Vector3(1.42, 0.022, 0.58), mat_inner)

	# Tiny exit threshold posts with warm lantern glow
	var post_glow_mat := _make_mat("", "", accent, 0.3, 0.0, Vector2.ONE, Color(1.0, 0.84, 0.42, 1.0), 1.6)
	_add_box(room_root, Vector3(-1.08, 1.16, half_d + 0.14), Vector3(0.18, 0.16, 0.18), post_glow_mat)
	_add_box(room_root, Vector3(1.08, 1.16, half_d + 0.14), Vector3(0.18, 0.16, 0.18), post_glow_mat)


func _build_shop_counter(cx: float, cz: float, width: float, accent: Color) -> void:
	var body_mat := _make_mat(WOOD_ALBEDO, "", Color(0.30, 0.19, 0.12, 1.0), 0.78, 0.04, Vector2(2.0, 0.8))
	var top_mat := _make_mat(WOOD_ALBEDO, "", Color(0.46, 0.30, 0.19, 1.0), 0.65, 0.06, Vector2(2.2, 0.6))
	var trim_mat := _make_mat("", "", accent.lerp(Color(0.95, 0.82, 0.42, 1.0), 0.45), 0.45, 0.3, Vector2.ONE)
	var paper_mat := _make_mat("", "", Color(0.92, 0.86, 0.70, 1.0), 0.85, 0.0, Vector2.ONE)
	var brass_glow := _make_mat("", "", Color(1.0, 0.82, 0.42, 1.0), 0.3, 0.2, Vector2.ONE, Color(1.0, 0.76, 0.32, 1.0), 1.8)

	_add_box(room_root, Vector3(cx, 0.46, cz), Vector3(width, 0.92, 0.68), body_mat)
	_add_box(room_root, Vector3(cx, 0.95, cz), Vector3(width + 0.16, 0.10, 0.78), top_mat)
	_add_box(room_root, Vector3(cx, 0.82, cz + 0.36), Vector3(width - 0.18, 0.08, 0.04), trim_mat)

	# Counter desk lantern & ledger scroll
	_add_box(room_root, Vector3(cx - width * 0.32, 1.12, cz + 0.08), Vector3(0.20, 0.24, 0.20), brass_glow)
	_add_box(room_root, Vector3(cx + width * 0.22, 1.02, cz + 0.06), Vector3(0.44, 0.04, 0.32), paper_mat)

	# Solid collider for counter
	_add_collider(room_root, Vector3(cx, 0.6, cz), Vector3(width + 0.12, 1.2, 0.76))


func _build_themed_furniture(b_id: StringName, half_w: float, half_d: float, accent: Color) -> void:
	var wood_dark := _make_mat(WOOD_ALBEDO, "", Color(0.26, 0.17, 0.11, 1.0), 0.82, 0.04, Vector2(1.4, 1.0))
	var wood_warm := _make_mat(WOOD_ALBEDO, "", Color(0.44, 0.28, 0.18, 1.0), 0.74, 0.04, Vector2(1.4, 1.0))
	var stone_dark := _make_mat(CASTLE_ALBEDO, CASTLE_NORMAL, Color(0.24, 0.23, 0.28, 1.0), 0.86, 0.08, Vector2(1.4, 1.2))
	var steel_mat := _make_mat("", "", Color(0.66, 0.70, 0.78, 1.0), 0.28, 0.82, Vector2.ONE)
	var gold_mat := _make_mat("", "", Color(0.95, 0.80, 0.34, 1.0), 0.32, 0.65, Vector2.ONE)

	match b_id:
		&"blacksmith":
			# Glowing stone forge + chimney on North-West back wall
			_add_box(room_root, Vector3(-half_w + 1.55, 1.1, -half_d + 0.65), Vector3(2.1, 2.2, 1.25), stone_dark)
			_add_box(room_root, Vector3(-half_w + 1.55, 2.65, -half_d + 0.45), Vector3(1.15, 1.35, 0.85), stone_dark)
			var ember_mat := _make_mat("", "", Color(1.0, 0.38, 0.08, 1.0), 0.4, 0.0, Vector2.ONE, Color(1.0, 0.42, 0.08, 1.0), 2.8)
			_add_box(room_root, Vector3(-half_w + 1.55, 0.68, -half_d + 1.05), Vector3(1.1, 0.55, 0.52), ember_mat)
			_add_room_light(Vector3(-half_w + 1.55, 1.2, -half_d + 1.65), Color(1.0, 0.48, 0.16, 1.0), 2.4, 7.5)
			_add_collider(room_root, Vector3(-half_w + 1.55, 0.8, -half_d + 0.65), Vector3(2.1, 1.6, 1.25))

			# Iron anvil in right foreground
			_add_box(room_root, Vector3(half_w - 1.55, 0.26, -0.35), Vector3(0.65, 0.52, 0.65), wood_dark)
			_add_box(room_root, Vector3(half_w - 1.55, 0.64, -0.35), Vector3(0.96, 0.28, 0.44), steel_mat)
			_add_collider(room_root, Vector3(half_w - 1.55, 0.5, -0.35), Vector3(1.0, 1.0, 0.7))

			# Weapon rack & barrels
			_build_weapon_rack(Vector3(half_w - 1.75, 0.0, -half_d + 0.85), wood_dark, steel_mat)
			_add_cutout_prop(PROP_BARRELS, Vector3(-half_w + 1.05, 0.0, half_d - 1.55), 1.45, Vector3(1.0, 1.0, 0.8), true)

		&"guild_hall":
			# Grand Guild Notice Board on North Wall
			_add_box(room_root, Vector3(0.0, 1.95, -half_d + 0.08), Vector3(3.4, 1.55, 0.16), wood_dark)
			var cork_mat := _make_mat("", "", Color(0.45, 0.31, 0.20, 1.0), 0.9, 0.0, Vector2.ONE)
			var parchment_mat := _make_mat("", "", Color(0.94, 0.88, 0.72, 1.0), 0.85, 0.0, Vector2.ONE)
			_add_box(room_root, Vector3(0.0, 1.95, -half_d + 0.16), Vector3(3.08, 1.25, 0.04), cork_mat)
			var note_xs: Array[float] = [-1.05, -0.35, 0.35, 1.05]
			for nx in note_xs:
				_add_box(room_root, Vector3(nx, 2.02, -half_d + 0.20), Vector3(0.46, 0.56, 0.02), parchment_mat)
			_add_room_light(Vector3(0.0, 2.6, -half_d + 1.4), accent, 1.8, 8.5)

			# Long oak tables on both wings + treasure chest + candelabras
			_build_table_with_candle(Vector3(-half_w + 2.15, 0.0, 0.55), 2.4, 1.15, wood_warm, gold_mat, true)
			_build_table_with_candle(Vector3(half_w - 2.15, 0.0, 0.55), 2.4, 1.15, wood_warm, gold_mat, true)
			_add_cutout_prop(PROP_BARRELS, Vector3(-half_w + 1.05, 0.0, -half_d + 1.1), 1.35, Vector3.ZERO, false)
			_build_chest(Vector3(half_w - 1.15, 0.0, -half_d + 0.95), wood_dark, gold_mat)

		&"armory":
			_build_weapon_rack(Vector3(-half_w + 1.9, 0.0, -half_d + 0.9), wood_dark, steel_mat)
			_build_weapon_rack(Vector3(half_w - 1.9, 0.0, -half_d + 0.9), wood_dark, steel_mat)
			_build_armor_stand(Vector3(-half_w + 1.25, 0.0, 0.65), wood_dark, steel_mat)
			_build_armor_stand(Vector3(half_w - 1.25, 0.0, 0.65), wood_dark, steel_mat)
			_add_cutout_prop(PROP_BARRELS, Vector3(-half_w + 1.1, 0.0, half_d - 1.45), 1.4, Vector3(0.9, 1.0, 0.8), true)
			_add_room_light(Vector3(0.0, 2.3, -half_d + 1.6), Color(1.0, 0.82, 0.45, 1.0), 1.6, 8.0)

		&"apothecary":
			# Alchemy shelves along back corners
			_build_bookshelf(Vector3(-half_w + 1.7, 0.0, -half_d + 0.55), 2.1, wood_dark, accent)
			_build_bookshelf(Vector3(half_w - 1.7, 0.0, -half_d + 0.55), 2.1, wood_dark, Color(0.56, 0.96, 0.80, 1.0))

			# Bubbling alchemy cauldron on west wing with teal light
			var cauldron_mat := _make_mat("", "", Color(0.16, 0.16, 0.20, 1.0), 0.42, 0.72, Vector2.ONE)
			var brew_mat := _make_mat("", "", Color(0.28, 0.95, 0.72, 1.0), 0.2, 0.0, Vector2.ONE, Color(0.32, 0.96, 0.74, 1.0), 2.4)
			var c_pos := Vector3(-half_w + 1.35, 0.0, 0.65)
			_add_cylinder(room_root, c_pos + Vector3(0.0, 0.48, 0.0), 0.52, 0.78, cauldron_mat)
			_add_cylinder(room_root, c_pos + Vector3(0.0, 0.88, 0.0), 0.42, 0.06, brew_mat)
			_add_collider(room_root, c_pos + Vector3(0.0, 0.5, 0.0), Vector3(1.1, 1.1, 1.1))
			_add_room_light(c_pos + Vector3(0.0, 1.35, 0.0), Color(0.36, 0.95, 0.76, 1.0), 2.1, 7.0)

			# Potted night botanical cutout
			_add_cutout_prop(PROP_TREE, Vector3(half_w - 1.25, 0.0, 1.25), 2.1, Vector3(0.9, 1.2, 0.9), true)

		&"tavern":
			# Warm hearth on west wall
			_add_box(room_root, Vector3(-half_w + 0.55, 1.05, -half_d + 1.65), Vector3(1.05, 2.1, 1.9), stone_dark)
			var hearth_glow := _make_mat("", "", Color(1.0, 0.44, 0.10, 1.0), 0.4, 0.0, Vector2.ONE, Color(1.0, 0.46, 0.12, 1.0), 2.5)
			_add_box(room_root, Vector3(-half_w + 0.85, 0.48, -half_d + 1.65), Vector3(0.55, 0.64, 1.05), hearth_glow)
			_add_room_light(Vector3(-half_w + 1.5, 1.15, -half_d + 1.65), Color(1.0, 0.58, 0.22, 1.0), 2.2, 8.5)

			# Three tavern tables + keg barrels
			_build_table_with_candle(Vector3(-half_w + 2.35, 0.0, 1.45), 1.85, 1.25, wood_warm, gold_mat, true)
			_build_table_with_candle(Vector3(half_w - 2.35, 0.0, 0.25), 1.85, 1.25, wood_warm, gold_mat, true)
			_build_table_with_candle(Vector3(half_w - 2.35, 0.0, 2.55), 1.85, 1.25, wood_warm, gold_mat, true)
			_add_cutout_prop(PROP_BARRELS, Vector3(half_w - 1.25, 0.0, -half_d + 1.05), 1.55, Vector3(1.0, 1.0, 0.8), true)

		&"library":
			# Rows of grand bookshelves
			_build_bookshelf(Vector3(-half_w + 2.1, 0.0, -half_d + 0.55), 2.8, wood_dark, accent)
			_build_bookshelf(Vector3(half_w - 2.1, 0.0, -half_d + 0.55), 2.8, wood_dark, Color(0.92, 0.72, 0.36, 1.0))
			_build_bookshelf(Vector3(-half_w + 1.35, 0.0, 0.8), 1.8, wood_dark, Color(0.54, 0.86, 0.98, 1.0))
			_build_bookshelf(Vector3(half_w - 1.35, 0.0, 0.8), 1.8, wood_dark, Color(0.86, 0.52, 0.95, 1.0))

			# Central grand scholar reading table
			_build_table_with_candle(Vector3(0.0, 0.0, 0.45), 3.1, 1.35, wood_warm, gold_mat, true)
			_add_room_light(Vector3(0.0, 2.2, 0.45), accent, 1.7, 8.5)

		&"noble_manor":
			# Ornate bed on west wing + chest on east wing + dining table
			_build_bed(Vector3(-half_w + 1.45, 0.0, -half_d + 1.45), wood_warm, accent)
			_build_chest(Vector3(half_w - 1.25, 0.0, -half_d + 1.0), wood_dark, gold_mat)
			_build_table_with_candle(Vector3(half_w - 2.1, 0.0, 0.95), 2.1, 1.25, wood_warm, gold_mat, true)
			_add_cutout_prop(PROP_TREE, Vector3(-half_w + 1.05, 0.0, 1.95), 2.0, Vector3(0.9, 1.2, 0.9), true)
			_add_room_light(Vector3(0.0, 2.3, -0.4), Color(1.0, 0.84, 0.46, 1.0), 1.6, 8.5)

		&"market_hall":
			_add_cutout_prop(PROP_STALL, Vector3(-half_w + 1.65, 0.0, -half_d + 1.55), 2.35, Vector3(2.1, 1.5, 1.1), true)
			_add_cutout_prop(PROP_STALL, Vector3(half_w - 1.65, 0.0, -half_d + 1.55), 2.35, Vector3(2.1, 1.5, 1.1), true)
			_add_cutout_prop(PROP_BARRELS, Vector3(-half_w + 1.15, 0.0, 1.35), 1.45, Vector3(1.0, 1.0, 0.8), true)
			_add_cutout_prop(PROP_BARRELS, Vector3(half_w - 1.15, 0.0, 1.35), 1.45, Vector3(1.0, 1.0, 0.8), true)
			_add_room_light(Vector3(0.0, 2.4, -0.5), accent.lerp(Color(1.0, 0.84, 0.46, 1.0), 0.5), 1.8, 8.5)

		&"house_sw", &"house_se":
			_build_bed(Vector3(-half_w + 1.35, 0.0, -half_d + 1.35), wood_warm, accent)
			_build_chest(Vector3(half_w - 1.15, 0.0, -half_d + 0.95), wood_dark, gold_mat)
			_build_table_with_candle(Vector3(half_w - 1.75, 0.0, 0.85), 1.7, 1.1, wood_warm, gold_mat, true)
			_build_bookshelf(Vector3(-half_w + 1.25, 0.0, 1.35), 1.65, wood_dark, accent)
			_add_room_light(Vector3(0.0, 2.2, 0.0), Color(1.0, 0.78, 0.45, 1.0), 1.5, 7.5)

		&"cottage_sw":
			# Night botanist conservatory
			_add_cutout_prop(PROP_TREE, Vector3(-half_w + 1.35, 0.0, -half_d + 1.45), 2.25, Vector3(1.0, 1.4, 1.0), true)
			_add_cutout_prop(PROP_TREE, Vector3(half_w - 1.35, 0.0, -half_d + 1.45), 2.25, Vector3(1.0, 1.4, 1.0), true)
			_build_table_with_candle(Vector3(-half_w + 1.8, 0.0, 1.05), 1.85, 1.1, wood_warm, gold_mat, true)
			_build_bookshelf(Vector3(half_w - 1.65, 0.0, 0.95), 1.9, wood_dark, accent)
			_add_room_light(Vector3(0.0, 2.2, 0.0), Color(0.56, 0.96, 0.76, 1.0), 1.6, 7.8)

		&"cottage_se":
			# Midnight bakery oven & warm dough tables
			_add_box(room_root, Vector3(-half_w + 1.35, 0.95, -half_d + 0.75), Vector3(1.8, 1.9, 1.15), stone_dark)
			var oven_glow := _make_mat("", "", Color(1.0, 0.48, 0.14, 1.0), 0.35, 0.0, Vector2.ONE, Color(1.0, 0.50, 0.14, 1.0), 2.6)
			_add_box(room_root, Vector3(-half_w + 1.35, 0.58, -half_d + 1.24), Vector3(0.95, 0.48, 0.22), oven_glow)
			_add_collider(room_root, Vector3(-half_w + 1.35, 0.8, -half_d + 0.75), Vector3(1.85, 1.6, 1.2))
			_build_table_with_candle(Vector3(half_w - 1.8, 0.0, 0.85), 1.9, 1.15, wood_warm, gold_mat, true)
			_add_cutout_prop(PROP_BARRELS, Vector3(-half_w + 1.15, 0.0, 1.25), 1.45, Vector3(1.0, 1.0, 0.8), true)
			_add_room_light(Vector3(-half_w + 1.4, 1.2, -half_d + 1.7), Color(1.0, 0.62, 0.24, 1.0), 2.1, 8.0)


func _build_table_with_candle(pos: Vector3, tw: float, td: float, wood_mat: Material, gold_mat: Material, add_coll: bool) -> void:
	_add_box(room_root, pos + Vector3(0.0, 0.68, 0.0), Vector3(tw, 0.10, td), wood_mat)
	var leg_offsets: Array[Vector2] = [
		Vector2(-tw * 0.40, -td * 0.38),
		Vector2(tw * 0.40, -td * 0.38),
		Vector2(-tw * 0.40, td * 0.38),
		Vector2(tw * 0.40, td * 0.38),
	]
	for lo in leg_offsets:
		_add_box(room_root, pos + Vector3(lo.x, 0.32, lo.y), Vector3(0.12, 0.64, 0.12), wood_mat)

	# Warm candle cluster
	var candle_wax := _make_mat("", "", Color(0.96, 0.92, 0.80, 1.0), 0.7, 0.0, Vector2.ONE)
	var flame_mat := _make_mat("", "", Color(1.0, 0.82, 0.38, 1.0), 0.2, 0.0, Vector2.ONE, Color(1.0, 0.72, 0.24, 1.0), 2.4)
	_add_cylinder(room_root, pos + Vector3(0.0, 0.76, 0.0), 0.16, 0.05, gold_mat)
	_add_cylinder(room_root, pos + Vector3(0.0, 0.88, 0.0), 0.06, 0.20, candle_wax)
	var flame := _add_sphere(room_root, pos + Vector3(0.0, 1.04, 0.0), 0.07, flame_mat)
	_sconce_flames.append({"node": flame, "phase": pos.x * 1.7 + pos.z, "scale": 1.0})

	if add_coll:
		_add_collider(room_root, pos + Vector3(0.0, 0.5, 0.0), Vector3(tw, 1.0, td))


func _build_bookshelf(pos: Vector3, sw: float, wood_mat: Material, accent: Color) -> void:
	_add_box(room_root, pos + Vector3(0.0, 1.15, 0.0), Vector3(sw, 2.3, 0.58), wood_mat)
	var book_colors: Array[Color] = [
		accent.darkened(0.15),
		Color(0.68, 0.24, 0.26, 1.0),
		Color(0.24, 0.46, 0.68, 1.0),
		Color(0.76, 0.62, 0.26, 1.0),
	]
	var shelf_ys: Array[float] = [0.55, 1.15, 1.75]
	for idx in range(shelf_ys.size()):
		var sy: float = shelf_ys[idx]
		var col: Color = book_colors[idx % book_colors.size()]
		var b_mat := _make_mat("", "", col, 0.8, 0.05, Vector2.ONE)
		_add_box(room_root, pos + Vector3(0.0, sy, 0.14), Vector3(sw - 0.24, 0.38, 0.34), b_mat)
	_add_collider(room_root, pos + Vector3(0.0, 1.1, 0.0), Vector3(sw, 2.2, 0.62))


func _build_bed(pos: Vector3, wood_mat: Material, accent: Color) -> void:
	var sheet_mat := _make_mat("", "", Color(0.88, 0.85, 0.78, 1.0), 0.9, 0.0, Vector2.ONE)
	var quilt_mat := _make_mat("", "", accent.darkened(0.32), 0.88, 0.0, Vector2.ONE)
	_add_box(room_root, pos + Vector3(0.0, 0.26, 0.0), Vector3(1.55, 0.36, 2.25), wood_mat)
	_add_box(room_root, pos + Vector3(0.0, 0.68, -1.04), Vector3(1.55, 0.95, 0.16), wood_mat)
	_add_box(room_root, pos + Vector3(0.0, 0.50, -0.58), Vector3(1.36, 0.22, 0.75), sheet_mat)
	_add_box(room_root, pos + Vector3(0.0, 0.52, 0.38), Vector3(1.42, 0.24, 1.25), quilt_mat)
	_add_collider(room_root, pos + Vector3(0.0, 0.5, 0.0), Vector3(1.55, 1.0, 2.25))


func _build_chest(pos: Vector3, wood_mat: Material, gold_mat: Material) -> void:
	_add_box(room_root, pos + Vector3(0.0, 0.32, 0.0), Vector3(1.15, 0.64, 0.68), wood_mat)
	_add_box(room_root, pos + Vector3(0.0, 0.44, 0.35), Vector3(0.18, 0.22, 0.05), gold_mat)
	_add_box(room_root, pos + Vector3(-0.42, 0.34, 0.0), Vector3(0.08, 0.68, 0.72), gold_mat)
	_add_box(room_root, pos + Vector3(0.42, 0.34, 0.0), Vector3(0.08, 0.68, 0.72), gold_mat)
	_add_collider(room_root, pos + Vector3(0.0, 0.4, 0.0), Vector3(1.18, 0.8, 0.72))


func _build_weapon_rack(pos: Vector3, wood_mat: Material, steel_mat: Material) -> void:
	_add_box(room_root, pos + Vector3(0.0, 0.78, 0.0), Vector3(1.75, 1.55, 0.24), wood_mat)
	var blade_xs: Array[float] = [-0.54, 0.0, 0.54]
	for bx in blade_xs:
		_add_box(room_root, pos + Vector3(bx, 0.85, 0.14), Vector3(0.08, 1.15, 0.06), steel_mat)
	_add_collider(room_root, pos + Vector3(0.0, 0.75, 0.0), Vector3(1.75, 1.5, 0.42))


func _build_armor_stand(pos: Vector3, wood_mat: Material, steel_mat: Material) -> void:
	_add_cylinder(room_root, pos + Vector3(0.0, 0.08, 0.0), 0.38, 0.16, wood_mat)
	_add_cylinder(room_root, pos + Vector3(0.0, 0.75, 0.0), 0.07, 1.25, wood_mat)
	_add_box(room_root, pos + Vector3(0.0, 1.08, 0.0), Vector3(0.56, 0.62, 0.30), steel_mat)
	_add_sphere(room_root, pos + Vector3(0.0, 1.56, 0.0), 0.19, steel_mat)
	_add_collider(room_root, pos + Vector3(0.0, 0.8, 0.0), Vector3(0.75, 1.6, 0.75))


func _add_sconce(pos: Vector3, dir_x: float, light_col: Color, with_light: bool) -> void:
	var iron_mat := _make_mat("", "", Color(0.18, 0.18, 0.22, 1.0), 0.45, 0.75, Vector2.ONE)
	var flame_mat := _make_mat("", "", Color(1.0, 0.82, 0.40, 1.0), 0.2, 0.0, Vector2.ONE, light_col, 2.5)
	_add_box(room_root, pos + Vector3(dir_x * 0.10, 0.0, 0.0), Vector3(0.24, 0.08, 0.08), iron_mat)
	_add_cylinder(room_root, pos + Vector3(dir_x * 0.20, 0.12, 0.0), 0.07, 0.18, iron_mat)
	var flame := _add_sphere(room_root, pos + Vector3(dir_x * 0.20, 0.28, 0.0), 0.10, flame_mat)
	_sconce_flames.append({"node": flame, "phase": pos.x + pos.z, "scale": 1.0})
	if with_light:
		_add_room_light(pos + Vector3(dir_x * 0.55, 0.25, 0.0), light_col, 1.55, 7.8)


func _add_room_light(pos: Vector3, col: Color, energy: float, light_range: float) -> void:
	if _light_count >= 4:
		return
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = col
	light.light_energy = energy
	light.omni_range = light_range
	light.omni_attenuation = 1.4
	light.shadow_enabled = false
	room_root.add_child(light)
	_light_count += 1


func _add_cutout_prop(tex_path: String, pos: Vector3, height_m: float, collider_size: Vector3, add_coll: bool) -> void:
	var tex := _load_tex(tex_path)
	if tex == null:
		return
	var spr := Sprite3D.new()
	spr.texture = tex
	spr.pixel_size = height_m / float(maxi(1, tex.get_height()))
	spr.centered = true
	spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	spr.shaded = true
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spr.position = pos + Vector3(0.0, height_m * 0.5, 0.0)
	room_root.add_child(spr)
	if add_coll and collider_size != Vector3.ZERO:
		_add_collider(room_root, pos + Vector3(0.0, collider_size.y * 0.5, 0.0), collider_size)


func _spawn_dust_motes(half_w: float, half_d: float, accent: Color) -> void:
	var tex := _load_tex(SOFT_GLOW)
	if tex == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 4077
	for _i in range(14):
		var spr := Sprite3D.new()
		spr.texture = tex
		spr.pixel_size = 0.008
		spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		spr.modulate = accent.lerp(Color(1.0, 0.90, 0.56, 1.0), 0.65)
		spr.modulate.a = 0.34
		var base_pos := Vector3(
			rng.randf_range(-half_w + 1.0, half_w - 1.0),
			rng.randf_range(0.85, 2.55),
			rng.randf_range(-half_d + 1.0, half_d - 1.0)
		)
		spr.position = base_pos
		room_root.add_child(spr)
		_dust_motes.append({"node": spr, "base": base_pos, "phase": rng.randf_range(0.0, TAU)})


func _add_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


func _add_cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 14
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _add_sphere(parent: Node3D, pos: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 10
	mesh.rings = 6
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _add_collider(parent: Node3D, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	parent.add_child(body)


func _make_mat(
	albedo_path: String,
	normal_path: String,
	tint: Color,
	roughness: float,
	metallic: float,
	uv_scale: Vector2,
	emission: Color = Color.BLACK,
	emission_energy: float = 0.0
) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = roughness
	mat.metallic = metallic
	mat.uv1_scale = Vector3(uv_scale.x, uv_scale.y, 1.0)
	if not albedo_path.is_empty():
		var tex := _load_tex(albedo_path)
		if tex != null:
			mat.albedo_texture = tex
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not normal_path.is_empty():
		var n_tex := _load_tex(normal_path)
		if n_tex != null:
			mat.normal_enabled = true
			mat.normal_texture = n_tex
			mat.normal_scale = 0.75
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_energy
		if not albedo_path.is_empty() and mat.albedo_texture != null:
			mat.emission_texture = mat.albedo_texture
			mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	return mat


func _load_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null:
		var abs_path: String = ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			var img := Image.new()
			if img.load(abs_path) == OK:
				tex = ImageTexture.create_from_image(img)
	_tex_cache[path] = tex
	return tex
