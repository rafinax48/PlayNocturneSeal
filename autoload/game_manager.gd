extends Node

enum GameState {
	MENU,
	LOBBY,
	PLAYING,
	LEVEL_UP,
	PAUSED,
	GAME_OVER,
	STAGE_CLEAR,
}

const TOTAL_STAGES := 10
const MAIN_MENU_SCENE := "res://ui/main_menu.tscn"
const LOBBY_SCENE := "res://stages/kingdom_lobby.tscn"
const INTERIOR_SCENE := "res://stages/building_interior.tscn"
const ARENA_SCENE := "res://stages/shrine_arena.tscn"

signal state_changed(new_state: GameState)
signal kill_count_changed(total_kills: int)

var state: GameState = GameState.MENU
var elapsed_time: float = 0.0
var kill_count: int = 0
var last_run_gold: int = 0
var player: Node = null

var current_stage_number: int = 1
var current_stage_data: StageData = null
var current_building_id: StringName = &""
var lobby_return_pos: Vector2 = Vector2(0.0, -8.8)
var boss_stage_active: bool = false
var _stashed_lobby: Node = null


func _exit_tree() -> void:
	clear_stashed_lobby()


func stash_lobby_node(node: Node) -> void:
	if _stashed_lobby != null and _stashed_lobby != node and is_instance_valid(_stashed_lobby):
		_stashed_lobby.free()
	_stashed_lobby = node


func pop_stashed_lobby_node() -> Node:
	var n: Node = _stashed_lobby
	_stashed_lobby = null
	if n != null and is_instance_valid(n):
		return n
	return null


func clear_stashed_lobby() -> void:
	if _stashed_lobby != null and is_instance_valid(_stashed_lobby):
		if _stashed_lobby.get_parent() == null:
			_stashed_lobby.free()
		else:
			_stashed_lobby.queue_free()
	_stashed_lobby = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	current_stage_data = get_stage_data(1)
	EventBus.enemy_died.connect(_on_enemy_died)
	EventBus.player_died.connect(_on_player_died)


func _process(delta: float) -> void:
	if state == GameState.PLAYING:
		elapsed_time += delta
		var stg := get_current_stage()
		if not boss_stage_active and stg != null and elapsed_time >= stg.duration_seconds:
			trigger_stage_clear()


func trigger_stage_clear() -> void:
	if state != GameState.PLAYING:
		return
	PlayerProgress.record_stage_clear(current_stage_number)
	last_run_gold = PlayerProgress.award_run_gold(kill_count, current_stage_number, true)
	AudioManager.play_sfx(&"stage_clear", 0.0)
	set_state(GameState.STAGE_CLEAR)


func get_stage_data(stage_num: int) -> StageData:
	var clamped := clampi(stage_num, 1, TOTAL_STAGES)
	var path := "res://data/stages/stage_%02d.tres" % clamped
	return load(path) as StageData


func get_current_stage() -> StageData:
	if current_stage_data == null:
		current_stage_data = get_stage_data(current_stage_number)
	return current_stage_data


func start_new_run() -> void:
	elapsed_time = 0.0
	kill_count = 0
	last_run_gold = 0
	boss_stage_active = false
	set_state(GameState.PLAYING)
	kill_count_changed.emit(kill_count)


func set_state(new_state: GameState) -> void:
	state = new_state
	match state:
		GameState.MENU, GameState.LOBBY, GameState.PLAYING:
			get_tree().paused = false
		GameState.LEVEL_UP, GameState.PAUSED, GameState.GAME_OVER, GameState.STAGE_CLEAR:
			get_tree().paused = true
	state_changed.emit(state)


func start_stage(stage_num: int) -> void:
	clear_stashed_lobby()
	current_stage_number = clampi(stage_num, 1, TOTAL_STAGES)
	current_stage_data = get_stage_data(current_stage_number)
	PoolManager.clear_all()
	player = null
	get_tree().paused = false
	start_new_run()
	get_tree().change_scene_to_file(ARENA_SCENE)


func next_stage() -> void:
	if current_stage_number < TOTAL_STAGES:
		start_stage(current_stage_number + 1)
	else:
		go_to_lobby()


func go_to_lobby(reset_spawn: bool = true) -> void:
	PoolManager.clear_all()
	player = null
	current_building_id = &""
	if reset_spawn:
		clear_stashed_lobby()
		lobby_return_pos = Vector2(0.0, -8.8)
	set_state(GameState.LOBBY)
	get_tree().change_scene_to_file(LOBBY_SCENE)


func enter_building(building_id: StringName, return_pos: Vector2) -> void:
	PoolManager.clear_all()
	player = null
	current_building_id = building_id
	lobby_return_pos = return_pos
	set_state(GameState.LOBBY)

	var tree := get_tree()
	var cur := tree.current_scene
	if cur != null and cur.scene_file_path == LOBBY_SCENE:
		var root := tree.root
		if cur.get_parent() == root:
			root.remove_child(cur)
		stash_lobby_node(cur)
		var int_packed := load(INTERIOR_SCENE) as PackedScene
		if int_packed != null:
			var int_inst := int_packed.instantiate()
			root.add_child(int_inst)
			tree.current_scene = int_inst
			return
	tree.change_scene_to_file(INTERIOR_SCENE)


func exit_building_to_lobby() -> void:
	var restored := pop_stashed_lobby_node()
	if restored != null:
		PoolManager.clear_all()
		player = null
		current_building_id = &""
		set_state(GameState.LOBBY)
		var tree := get_tree()
		var root := tree.root
		var cur := tree.current_scene
		if cur != null and cur != restored:
			if cur.get_parent() == root:
				root.remove_child(cur)
			cur.queue_free()
		root.add_child(restored)
		tree.current_scene = restored
		if restored.has_method(&"on_return_from_building"):
			restored.call(&"on_return_from_building")
		return
	go_to_lobby(false)


func go_to_arena() -> void:
	start_stage(current_stage_number)


func go_to_main_menu() -> void:
	clear_stashed_lobby()
	PoolManager.clear_all()
	player = null
	set_state(GameState.MENU)
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func restart_run() -> void:
	PoolManager.clear_all()
	player = null
	get_tree().paused = false
	start_new_run()
	get_tree().reload_current_scene()


func _on_enemy_died(_world_pos: Vector2, _enemy_data: Resource) -> void:
	kill_count += 1
	PlayerProgress.record_dungeon_kill(current_stage_number)
	kill_count_changed.emit(kill_count)


func _on_player_died() -> void:
	last_run_gold = PlayerProgress.award_run_gold(kill_count, current_stage_number, false)
	set_state(GameState.GAME_OVER)
