extends Control

signal dialogue_closed()

const DIALOGUE_PATH := "res://data/dialogue/kingdom_npcs.json"

@onready var speaker_label: Label = $BottomCenter/Panel/Margin/VBox/SpeakerLabel
@onready var line_label: Label = $BottomCenter/Panel/Margin/VBox/LineLabel
@onready var choices_box: VBoxContainer = $BottomCenter/Panel/Margin/VBox/ChoicesBox

var _all_graphs: Dictionary = {}
var _active_graph: Dictionary = {}


func _ready() -> void:
	visible = false
	var file := FileAccess.open(DIALOGUE_PATH, FileAccess.READ)
	if file != null:
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if parsed is Dictionary:
			_all_graphs = parsed as Dictionary


func start_dialogue(dialogue_id: String) -> void:
	if not _all_graphs.has(dialogue_id):
		dialogue_closed.emit()
		return
	_active_graph = _all_graphs[dialogue_id] as Dictionary
	var start_node := str(_active_graph.get("start", ""))
	visible = true
	_show_node(start_node)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"pause"):
		_close()
		get_viewport().set_input_as_handled()


func _show_node(node_id: String) -> void:
	var nodes: Dictionary = _active_graph.get("nodes", {})
	if not nodes.has(node_id):
		_close()
		return

	var node: Dictionary = nodes[node_id] as Dictionary
	if bool(node.get("end", false)):
		_close()
		return

	var speaker := str(node.get("speaker", "NPC"))
	var role := str(node.get("role", ""))
	speaker_label.text = "%s — %s" % [speaker, role] if not role.is_empty() else speaker
	line_label.text = str(node.get("line", ""))

	for child in choices_box.get_children():
		child.queue_free()

	var first_btn: Button = null
	if node.has("choices"):
		var choices: Array = node["choices"]
		for c in choices:
			var choice := c as Dictionary
			var btn := Button.new()
			btn.text = "> " + str(choice.get("text", "..."))
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.pressed.connect(_show_node.bind(str(choice.get("to", "end"))))
			choices_box.add_child(btn)
			if first_btn == null:
				first_btn = btn
	else:
		var next_id := str(node.get("next", "end"))
		var btn := Button.new()
		btn.text = "Tutup" if next_id == "end" else "Lanjut"
		btn.pressed.connect(_show_node.bind(next_id))
		choices_box.add_child(btn)
		first_btn = btn

	if first_btn != null:
		first_btn.call_deferred(&"grab_focus")


func _close() -> void:
	visible = false
	_active_graph = {}
	dialogue_closed.emit()
