extends Node

signal minion_progress_changed(remaining: int, total: int)
signal boss_spawned(boss: Node3D)
signal final_boss_spawned(boss: Node3D)

const ENEMY_SCENE := "res://entities/enemies/enemy_3d.tscn"
const BOSS_FASE1_SCENE := "res://entities/enemies/boss_fase1_3d.tscn"
const BOSS_FASE_AKHIR_SCENE := "res://entities/enemies/boss_fase_akhir_3d.tscn"
const SHARD_SCENE := "res://entities/pickups/soul_shard_3d.tscn"
const LEVEL5_TOTAL_MINIONS := 24
const MAX_ACTIVE_SHARDS := 60

var player: Node3D
var enemies_parent: Node3D
var pickups_parent: Node3D
var effects_parent: Node3D

var spawn_bounds: Rect2 = Rect2(-19.5, -19.5, 39.0, 39.0)
var max_enemies: int = 85

var _stage_enemies: Array[EnemyData] = []
var _elite_enemy: EnemyData
var _hp_mult: float = 1.0
var _spawn_rate_mult: float = 1.0

var _spawn_timer: float = 0.6
var _elite_timer: float = 28.0

var _is_level5_boss_stage: bool = false
var _is_level10_final_stage: bool = false
var _level5_spawned_minions: int = 0
var _level5_defeated_minions: int = 0
var _boss_spawned_flag: bool = false
var _final_boss_spawned_flag: bool = false


func setup(p_player: Node3D, p_enemies: Node3D, p_pickups: Node3D, p_effects: Node3D = null) -> void:
	player = p_player
	enemies_parent = p_enemies
	pickups_parent = p_pickups
	effects_parent = p_effects
	if not EventBus.enemy_died.is_connected(_on_enemy_died):
		EventBus.enemy_died.connect(_on_enemy_died)


func configure_stage(stage: StageData) -> void:
	_stage_enemies.clear()
	_is_level5_boss_stage = false
	_is_level10_final_stage = false
	_level5_spawned_minions = 0
	_level5_defeated_minions = 0
	_boss_spawned_flag = false
	_final_boss_spawned_flag = false
	if stage != null:
		max_enemies = stage.max_enemies
		_hp_mult = stage.hp_multiplier
		_spawn_rate_mult = stage.spawn_rate_multiplier
		_is_level5_boss_stage = stage.stage_number == 5
		_is_level10_final_stage = stage.stage_number == 10
		if _is_level5_boss_stage:
			GameManager.boss_stage_active = true
			minion_progress_changed.emit(LEVEL5_TOTAL_MINIONS, LEVEL5_TOTAL_MINIONS)
		elif _is_level10_final_stage:
			GameManager.boss_stage_active = true
			call_deferred(&"_spawn_level10_phase1_boss")
		for p in stage.enemy_paths:
			var ed := load(p) as EnemyData
			if ed != null:
				_stage_enemies.append(ed)
		if stage.elite_enemy_path != "":
			_elite_enemy = load(stage.elite_enemy_path) as EnemyData

	if _stage_enemies.is_empty():
		_stage_enemies.append(load("res://data/enemies/shadow_wisp.tres") as EnemyData)
	if _elite_enemy == null:
		_elite_enemy = load("res://data/enemies/oni_brute.tres") as EnemyData


func set_spawn_bounds(bounds: Rect2) -> void:
	spawn_bounds = bounds


func _physics_process(delta: float) -> void:
	if GameManager.state != GameManager.GameState.PLAYING:
		return
	if player == null or enemies_parent == null or _stage_enemies.is_empty():
		return

	if _is_level10_final_stage:
		return

	if _is_level5_boss_stage:
		if not _boss_spawned_flag:
			if _level5_spawned_minions < LEVEL5_TOTAL_MINIONS:
				_spawn_timer -= delta
				if _spawn_timer <= 0.0:
					_spawn_level5_minion_batch()
					_spawn_timer = 0.95
			elif _count_active_enemies() == 0:
				_spawn_level5_boss()
		_apply_separation()
		return

	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_wave_batch()
		var progress_t: float = clampf(GameManager.elapsed_time / 60.0, 0.0, 1.0)
		var base_cd: float = lerpf(1.25, 0.45, progress_t) / maxf(0.4, _spawn_rate_mult)
		_spawn_timer = base_cd

	_elite_timer -= delta
	if _elite_timer <= 0.0 and _elite_enemy != null:
		_elite_timer = 26.0
		_spawn_enemy(_elite_enemy, _hp_mult * 1.15)

	_apply_separation()


func _spawn_level5_minion_batch() -> void:
	var active: int = _count_active_enemies()
	var left_to_spawn: int = LEVEL5_TOTAL_MINIONS - _level5_spawned_minions
	if left_to_spawn <= 0 or active >= 16:
		return
	var batch: int = mini(4, mini(left_to_spawn, 16 - active))
	for _i in batch:
		var ed: EnemyData = _stage_enemies[randi() % _stage_enemies.size()]
		_spawn_enemy(ed, _hp_mult)
		_level5_spawned_minions += 1


func _spawn_level5_boss() -> void:
	if _boss_spawned_flag:
		return
	_boss_spawned_flag = true
	var packed := load(BOSS_FASE1_SCENE) as PackedScene
	if packed == null:
		return
	var boss := packed.instantiate() as Node3D
	enemies_parent.add_child(boss)
	var spawn_z := clampf(player.global_position.z - 8.5, spawn_bounds.position.y + 2.0, spawn_bounds.end.y - 2.0)
	var spawn_x := clampf(player.global_position.x, spawn_bounds.position.x + 2.0, spawn_bounds.end.x - 2.0)
	boss.global_position = Vector3(spawn_x, 0.0, spawn_z)
	boss.call(&"setup_boss", player, effects_parent if effects_parent != null else enemies_parent, spawn_bounds)
	EventBus.camera_shake_requested.emit(0.55)
	AudioManager.play_sfx(&"level_up", 0.0)
	boss_spawned.emit(boss)


func _spawn_level10_phase1_boss() -> void:
	if _boss_spawned_flag or enemies_parent == null:
		return
	_boss_spawned_flag = true
	var packed := load(BOSS_FASE1_SCENE) as PackedScene
	if packed == null:
		return
	var boss := packed.instantiate() as Node3D
	boss.set(&"triggers_phase2_transform", true)
	enemies_parent.add_child(boss)
	boss.global_position = Vector3(0.0, 0.0, -7.5)
	boss.call(&"setup_boss", player, effects_parent if effects_parent != null else enemies_parent, spawn_bounds)
	if boss.has_signal(&"phase2_transform_ready"):
		boss.connect(&"phase2_transform_ready", Callable(self, &"spawn_level10_final_boss"))
	EventBus.camera_shake_requested.emit(0.55)
	AudioManager.play_sfx(&"level_up", 0.0)
	boss_spawned.emit(boss)


func spawn_level10_final_boss() -> void:
	if _final_boss_spawned_flag or enemies_parent == null:
		return
	_final_boss_spawned_flag = true
	var packed := load(BOSS_FASE_AKHIR_SCENE) as PackedScene
	if packed == null:
		return
	var boss := packed.instantiate() as Node3D
	enemies_parent.add_child(boss)
	boss.global_position = Vector3(0.0, 0.0, -9.8)
	boss.call(&"setup_boss", player, effects_parent if effects_parent != null else enemies_parent, spawn_bounds)
	EventBus.camera_shake_requested.emit(0.75)
	AudioManager.play_sfx(&"level_up", 0.0)
	final_boss_spawned.emit(boss)


func _count_active_enemies() -> int:
	var c: int = 0
	for child in enemies_parent.get_children():
		if child is Node3D and (child as Node3D).visible:
			c += 1
	return c


func _spawn_wave_batch() -> void:
	var active: int = _count_active_enemies()
	if active >= max_enemies:
		return
	var batch: int = mini(3, max_enemies - active)
	for _i in batch:
		var ed: EnemyData = _stage_enemies[randi() % _stage_enemies.size()]
		var scale: float = _hp_mult * (1.0 + GameManager.elapsed_time * 0.008)
		_spawn_enemy(ed, scale)


func _spawn_enemy(data: EnemyData, hp_scale: float) -> void:
	if data == null or enemies_parent == null or player == null:
		return
	var angle: float = randf() * TAU
	var dist: float = randf_range(12.5, 16.5)
	var sx: float = clampf(player.global_position.x + cos(angle) * dist, spawn_bounds.position.x + 1.0, spawn_bounds.end.x - 1.0)
	var sz: float = clampf(player.global_position.z + sin(angle) * dist, spawn_bounds.position.y + 1.0, spawn_bounds.end.y - 1.0)

	var enemy := PoolManager.acquire(ENEMY_SCENE, enemies_parent) as Node3D
	if enemy == null:
		return
	enemy.global_position = Vector3(sx, 0.0, sz)
	enemy.call(&"configure", data, hp_scale, player)


func _apply_separation() -> void:
	var active_list: Array[Node3D] = []
	for child in enemies_parent.get_children():
		if child is Node3D and (child as Node3D).visible and child.get(&"separation_push") is Vector3:
			active_list.append(child as Node3D)

	var n: int = active_list.size()
	if n < 2:
		return
	var min_sep: float = 0.85
	var min_sep_sq: float = min_sep * min_sep
	for i in n:
		var a := active_list[i]
		for j in range(i + 1, mini(n, i + 8)):
			var b := active_list[j]
			var dx: float = b.global_position.x - a.global_position.x
			var dz: float = b.global_position.z - a.global_position.z
			var d_sq: float = dx * dx + dz * dz
			if d_sq > 0.0001 and d_sq < min_sep_sq:
				var inv_d: float = 1.0 / sqrt(d_sq)
				var push := Vector3(dx * inv_d * 1.4, 0.0, dz * inv_d * 1.4)
				b.set(&"separation_push", (b.get(&"separation_push") as Vector3) + push)
				a.set(&"separation_push", (a.get(&"separation_push") as Vector3) - push)


func _on_enemy_died(world_pos: Vector2, enemy_data: Resource) -> void:
	if _is_level5_boss_stage and not _boss_spawned_flag:
		_level5_defeated_minions += 1
		var rem: int = maxi(0, LEVEL5_TOTAL_MINIONS - _level5_defeated_minions)
		minion_progress_changed.emit(rem, LEVEL5_TOTAL_MINIONS)
	if pickups_parent == null or not is_instance_valid(pickups_parent):
		return
	var xp_val: int = 5
	if enemy_data is EnemyData:
		xp_val = (enemy_data as EnemyData).xp_value

	# Cap active shard nodes by merging overflow XP into the nearest visible shard.
	var active_count: int = 0
	var nearest_shard: Node3D = null
	var nearest_d2: float = INF
	for ch in pickups_parent.get_children():
		if ch is Node3D and (ch as Node3D).visible:
			active_count += 1
			var s_node := ch as Node3D
			var dx: float = s_node.global_position.x - world_pos.x
			var dz: float = s_node.global_position.z - world_pos.y
			var d2: float = dx * dx + dz * dz
			if d2 < nearest_d2:
				nearest_d2 = d2
				nearest_shard = s_node
	if active_count >= MAX_ACTIVE_SHARDS and nearest_shard != null:
		nearest_shard.set(&"xp_value", int(nearest_shard.get(&"xp_value")) + xp_val)
		return

	var shard := PoolManager.acquire(SHARD_SCENE, pickups_parent) as Node3D
	if shard == null:
		return
	shard.global_position = Vector3(world_pos.x, 0.0, world_pos.y)
	shard.call(&"setup", xp_val, player)
