extends Node3D

const FLOATING_DAMAGE_SCENE := "res://systems/floating_damage_3d.tscn"

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var key_light: DirectionalLight3D = $KeyLight
@onready var shrine_map: Node3D = $ShrineMap3D
@onready var player: CharacterBody3D = $World/Player3D
@onready var pickups: Node3D = $World/Pickups
@onready var enemies: Node3D = $World/Enemies
@onready var projectiles: Node3D = $World/Projectiles
@onready var effects: Node3D = $World/Effects
@onready var hd2d_camera: Camera3D = $HD2DCamera3D
@onready var wave_spawner: Node = $WaveSpawner3D
@onready var upgrade_system: Node = $UpgradeSystem
@onready var hud: Control = $UILayer/HUD
@onready var level_up_modal: Control = $UILayer/LevelUpModal


func _ready() -> void:
	GameManager.start_new_run()
	var stage := GameManager.get_current_stage()

	if key_light != null:
		key_light.rotation_degrees = Vector3(-44.0, -34.0, 0.0)

	if stage != null:
		if world_env != null and world_env.environment != null:
			world_env.environment.ambient_light_color = stage.ambient_color * 0.48
			world_env.environment.fog_light_color = stage.ambient_color * 0.24
		if key_light != null:
			key_light.light_color = Color(0.58, 0.68, 0.95).lerp(stage.lantern_light_color, 0.25)
			key_light.light_energy = 0.68
		AudioManager.play_music(stage.bgm_path)
		hud.call(&"set_stage_info", stage)

	upgrade_system.call(&"setup", player)

	var starting_weapon := load(PlayerProgress.get_equipped_weapon_path()) as WeaponData
	if starting_weapon == null:
		starting_weapon = load("res://data/weapons/ofuda_barrage.tres") as WeaponData
	player.call(&"initialize_weapons", projectiles, starting_weapon)
	wave_spawner.call(&"setup", player, enemies, pickups, effects)
	wave_spawner.connect(&"minion_progress_changed", Callable(hud, &"set_minion_objective"))
	wave_spawner.connect(&"boss_spawned", Callable(self, &"_on_boss_spawned"))
	wave_spawner.connect(&"final_boss_spawned", Callable(self, &"_on_final_boss_spawned"))
	wave_spawner.call(&"configure_stage", stage)

	if shrine_map != null:
		shrine_map.call(&"configure_stage", stage)
		wave_spawner.call(&"set_spawn_bounds", shrine_map.call(&"get_playable_bounds"))
	if hd2d_camera != null:
		hd2d_camera.call(&"set_bounds", Vector2(-13.0, -13.0), Vector2(13.0, 13.0))

	upgrade_system.connect(&"choices_generated", Callable(level_up_modal, &"show_choices"))
	level_up_modal.connect(&"choice_selected", Callable(upgrade_system, &"apply_choice"))
	EventBus.damage_dealt.connect(_on_damage_dealt)


func _on_boss_spawned(boss: Node3D) -> void:
	if boss == null:
		return
	if hud != null:
		hud.call(&"show_boss_bar", "PARASITE LORD · FASE 1", 2000.0)
		boss.connect(&"boss_hp_changed", Callable(hud, &"update_boss_hp"))
		boss.connect(&"boss_skill_announced", Callable(hud, &"show_boss_skill"))
	if not bool(boss.get(&"triggers_phase2_transform")):
		boss.connect(&"boss_defeated", Callable(self, &"_on_boss_defeated"))


func _on_final_boss_spawned(boss: Node3D) -> void:
	if boss == null:
		return
	if player != null:
		player.set(&"north_wall_limit", -5.8)
	if hd2d_camera != null and hd2d_camera.has_method(&"set_boss_colossus_view"):
		hd2d_camera.call(&"set_boss_colossus_view", true)
	if hud != null:
		hud.call(&"show_boss_bar", "PARASITE OVERLORD · FASE AKHIR", 6000.0)
		boss.connect(&"boss_hp_changed", Callable(hud, &"update_boss_hp"))
		boss.connect(&"boss_skill_announced", Callable(hud, &"show_boss_skill"))
	boss.connect(&"boss_defeated", Callable(self, &"_on_boss_defeated"))


func _on_boss_defeated() -> void:
	if player != null:
		player.set(&"north_wall_limit", -999.0)
	if hd2d_camera != null and hd2d_camera.has_method(&"set_boss_colossus_view"):
		hd2d_camera.call(&"set_boss_colossus_view", false)
	if hud != null:
		hud.call(&"hide_boss_bar")
	GameManager.trigger_stage_clear()


func _on_damage_dealt(world_pos: Vector2, amount: float, is_crit: bool, is_player_hit: bool) -> void:
	var popup := PoolManager.acquire(FLOATING_DAMAGE_SCENE, effects) as Node3D
	if popup == null:
		return
	popup.global_position = Vector3(world_pos.x + randf_range(-0.22, 0.22), 1.35, world_pos.y)
	popup.call(&"setup", amount, is_crit, is_player_hit)
