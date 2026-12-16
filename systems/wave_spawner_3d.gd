extends Node

const ENEMY_SCENE := "res://entities/enemies/enemy_3d.tscn"
const SHARD_SCENE := "res://entities/pickups/soul_shard_3d.tscn"

var player: Node3D
var enemies_parent: Node3D
var pickups_parent: Node3D

var spawn_bounds: Rect2 = Rect2(-19.5, -19.5, 39.0, 39.0)
var max_enemies: int = 85

var _stage_enemies: Array[EnemyData] = []
var _elite_enemy: EnemyData
var _hp_mult: float = 1.0
var _spawn_rate_mult: float = 1.0

var _spawn_timer: float = 0.6
var _elite_timer: float = 28.0


func setup(p_player: Node3D, p_enemies: Node3D, p_pickups: Node3D) -> void:
	player = p_player
	enemies_parent = p_enemies
	pickups_parent = p_pickups
	if not EventBus.enemy_died.is_connected(_on_enemy_died):
		EventBus.enemy_died.connect(_on_enemy_died)


func configure_stage(stage: StageData) -> void:
	_stage_enemies.clear()
	if stage != null:
		max_enemies = stage.max_enemies
		_hp_mult = stage.hp_multiplier
		_spawn_rate_mult = stage.spawn_rate_multiplier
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
		if child is Node3D and (child as Node3D).visible:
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
	if pickups_parent == null or not is_instance_valid(pickups_parent):
		return
	var shard := PoolManager.acquire(SHARD_SCENE, pickups_parent) as Node3D
	if shard == null:
		return
	shard.global_position = Vector3(world_pos.x, 0.0, world_pos.y)
	var xp_val: int = 5
	if enemy_data is EnemyData:
		xp_val = (enemy_data as EnemyData).xp_value
	shard.call(&"setup", xp_val, player)
