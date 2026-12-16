class_name StageData
extends Resource

@export var stage_number: int = 1
@export var id: StringName = &"stage_01"
@export var stage_name: String = "Midnight Shrine"
@export var subtitle: String = "Courtyard of Whispering Seals"
@export var duration_seconds: float = 60.0
@export var bgm_path: String = "res://assets/audio/bgm/stage_01.wav"
@export var bgm_title: String = "Nocturne Bell"
@export var ambient_color: Color = Color(0.42, 0.37, 0.56, 1.0)
@export var ground_tint: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var decor_tint: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var obstacle_tint: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var lantern_light_color: Color = Color(1.0, 0.58, 0.34, 1.0)
@export var accent_color: Color = Color(0.75, 0.38, 0.98, 1.0)
@export var layout_style: StringName = &"shrine"
@export var enemy_paths: Array[String] = []
@export var elite_enemy_path: String = "res://data/enemies/oni_brute.tres"
@export var hp_multiplier: float = 1.0
@export var spawn_rate_multiplier: float = 1.0
@export var max_enemies: int = 90
