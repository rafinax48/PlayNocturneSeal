class_name WeaponData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var accent_color: Color = Color(0.92, 0.28, 0.42, 1.0)
@export var max_level: int = 5
@export var base_damage: float = 18.0
@export var base_cooldown: float = 0.7
@export var base_area: float = 1.0
@export var base_count: int = 1
@export var base_speed: float = 480.0
@export var base_pierce: int = 1
@export var level_descriptions: Array[String] = []
@export_file("*.gd") var weapon_script_path: String = ""
