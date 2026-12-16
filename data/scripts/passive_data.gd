class_name PassiveData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var accent_color: Color = Color(0.65, 0.42, 0.96, 1.0)
@export var max_level: int = 5
@export var stat_key: StringName = &""
@export var value_per_level: float = 0.1
@export var is_percent: bool = true
