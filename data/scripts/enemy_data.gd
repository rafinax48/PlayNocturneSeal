class_name EnemyData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export var max_hp: float = 24.0
@export var move_speed: float = 95.0
@export var contact_damage: float = 10.0
@export var xp_value: int = 5
@export var radius: float = 14.0
@export var primary_color: Color = Color(0.45, 0.25, 0.65, 1.0)
@export var glow_color: Color = Color(0.95, 0.25, 0.45, 1.0)
@export var visual_style: StringName = &"wisp"
@export var is_elite: bool = false
