extends Node

const ENEMY_SCENE := "res://entities/enemies/base_enemy.tscn"
const SHARD_SCENE := "res://entities/pickups/soul_shard.tscn"

const MAX_ACTIVE_SHARDS := 120
const CELL_SIZE := 38.0

var player: Node2D
var enemies_parent: Node2D
var pickups_parent: Node2D
var spawn_bounds: Rect2 = Rect2()

var _stage_enemies: Array[EnemyData] = []
var _elite_enemy: EnemyData
var _hp_mult: float = 1.0
var _spawn_rate_mult: float = 1.0
var _max_enemies: int = 90
var _stage_duration: float = 60.0

var _spawn_timer: float = 0.4
var _mid_elite_spawned: bool = false
var _late_elite_spawned: bool = false
var _next_periodic_elite: float = 38.0


func _ready() -> void:
	EventBus.enemy_died.connect(_on_enemy_died)


func setup(target_player: Node2D, enemy_container: Node2D, pickup_container: Node2D) -> void:
	player = target_player
	enemies_parent = enemy_container
	pickups_parent = pickup_container


func set_spawn_bounds(rect: Rect2) -> void:
	spawn_bounds = rect


func configure_stage(stage: StageData) -> void:
	_stage_enemies.clear()
	_mid_elite_spawned = false
	_late_elite_spawned = false

	if stage != null:
		for path in stage.enemy_paths:
			var data := load(path) as EnemyData
			if data != null:
				_stage_enemies.append(data)
		_elite_enemy = load(stage.elite_enemy_path) as EnemyData
		_hp_mult = stage.hp_multiplier
		_spawn_rate_mult = stage.spawn_rate_multiplier
		_max_enemies = stage.max_enemies
		_stage_duration = stage.duration_seconds
		_next_periodic_elite = stage.duration_seconds * 0.45

	if _stage_enemies.is_empty():
		var fallback := load("res://data/enemies/shadow_wisp.tres") as EnemyData
		if fallback != null:
			_stage_enemies.append(fallback)
	if _elite_enemy == null:
		_elite_enemy = load("res://data/enemies/oni_brute.tres") as EnemyData


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player) or enemies_parent == null:
		return

	_update_spawning(delta)
	_apply_soft_separation()


func _update_spawning(delta: float) -> void:
	var elapsed := GameManager.elapsed_time
	var progress := clampf(elapsed / maxf(1.0, _stage_duration), 0.0, 1.0)
	var active_count := _count_active_children(enemies_parent)

	if not _mid_elite_spawned and progress >= 0.45 and active_count < _max_enemies:
		_mid_elite_spawned = true
		_spawn_enemy(_elite_enemy, _get_hp_scale(progress))

	if not _late_elite_spawned and progress >= 0.78 and active_count < _max_enemies:
		_late_elite_spawned = true
		_spawn_enemy(_elite_enemy, _get_hp_scale(progress))
		_spawn_enemy(_elite_enemy, _get_hp_scale(progress))

	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return

	var base_interval := lerpf(1.02, 0.30, progress)
	_spawn_timer = maxf(0.20, base_interval / maxf(0.5, _spawn_rate_mult))

	if active_count >= _max_enemies:
		return

	var batch_size := 1 + int(progress * 2.5)
	var hp_scale := _get_hp_scale(progress)
	for _i in batch_size:
		if active_count >= _max_enemies:
			break
		var data := _pick_enemy_for_progress(progress)
		_spawn_enemy(data, hp_scale)
		active_count += 1


func _pick_enemy_for_progress(progress: float) -> EnemyData:
	if _stage_enemies.is_empty():
		return null
	if progress < 0.25 or _stage_enemies.size() == 1:
		return _stage_enemies[0]
	if progress < 0.55 and _stage_enemies.size() >= 2:
		return _stage_enemies[randi() % 2]
	if progress >= 0.7 and randf() < 0.06 and _elite_enemy != null:
		return _elite_enemy
	return _stage_enemies[randi() % _stage_enemies.size()]


func _get_hp_scale(progress: float) -> float:
	return _hp_mult * (1.0 + progress * 0.45)


func _spawn_enemy(data: EnemyData, hp_scale: float) -> void:
	if data == null:
		return
	var enemy := PoolManager.acquire(ENEMY_SCENE, enemies_parent)
	if enemy == null:
		return

	var pos := player.global_position
	for _attempt in 6:
		var angle := randf() * TAU
		var spawn_dist := randf_range(440.0, 620.0)
		var candidate := player.global_position + Vector2.from_angle(angle) * spawn_dist
		if spawn_bounds.has_area():
			candidate.x = clampf(candidate.x, spawn_bounds.position.x, spawn_bounds.end.x)
			candidate.y = clampf(candidate.y, spawn_bounds.position.y, spawn_bounds.end.y)
		pos = candidate
		if pos.distance_to(player.global_position) >= 260.0:
			break
	enemy.global_position = pos
	enemy.call(&"configure", data, hp_scale, player)


func _apply_soft_separation() -> void:
	var grid: Dictionary = {}
	var active: Array[Node2D] = []

	for child in enemies_parent.get_children():
		if not (child is Node2D):
			continue
		var node := child as Node2D
		if not node.visible:
			continue
		active.append(node)
		var cell := Vector2i(floori(node.global_position.x / CELL_SIZE), floori(node.global_position.y / CELL_SIZE))
		if not grid.has(cell):
			grid[cell] = []
		(grid[cell] as Array).append(node)

	for node in active:
		var cell := Vector2i(floori(node.global_position.x / CELL_SIZE), floori(node.global_position.y / CELL_SIZE))
		var push := Vector2.ZERO
		for ox in range(-1, 2):
			for oy in range(-1, 2):
				var key := Vector2i(cell.x + ox, cell.y + oy)
				if not grid.has(key):
					continue
				var bucket: Array = grid[key]
				for other_var in bucket:
					var other := other_var as Node2D
					if other == node:
						continue
					var diff := node.global_position - other.global_position
					var dist_sq := diff.length_squared()
					if dist_sq > 0.001 and dist_sq < 676.0:
						var dist := sqrt(dist_sq)
						push += (diff / dist) * (26.0 - dist) * 3.2
		node.set(&"separation_push", push.limit_length(85.0))


func _on_enemy_died(world_pos: Vector2, enemy_data: Resource) -> void:
	if pickups_parent == null:
		return
	var xp_val := 5
	if enemy_data is EnemyData:
		xp_val = (enemy_data as EnemyData).xp_value

	var active_shards := _get_active_shards()
	if active_shards.size() >= MAX_ACTIVE_SHARDS:
		var nearest: Node2D = active_shards[randi() % active_shards.size()]
		var best_dist := INF
		for shard in active_shards:
			var d := shard.global_position.distance_squared_to(world_pos)
			if d < best_dist:
				best_dist = d
				nearest = shard
		nearest.call(&"add_merged_xp", xp_val)
		return

	var shard := PoolManager.acquire(SHARD_SCENE, pickups_parent) as Node2D
	if shard == null:
		return
	shard.global_position = world_pos + Vector2(randf_range(-8.0, 8.0), randf_range(-8.0, 8.0))
	shard.call(&"configure", xp_val)


func _count_active_children(container: Node) -> int:
	var count := 0
	for child in container.get_children():
		if child is CanvasItem and (child as CanvasItem).visible:
			count += 1
	return count


func _get_active_shards() -> Array[Node2D]:
	var result: Array[Node2D] = []
	for child in pickups_parent.get_children():
		if child is Node2D and (child as Node2D).visible:
			result.append(child as Node2D)
	return result
