extends Control

signal choice_selected(choice: Dictionary)

@onready var cards_row: HBoxContainer = $CenterContainer/Panel/Margin/VBox/CardsRow

var _choices: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func show_choices(choices: Array) -> void:
	_choices = choices
	for child in cards_row.get_children():
		child.queue_free()

	for i in _choices.size():
		var choice: Dictionary = _choices[i]
		cards_row.add_child(_build_card(i, choice))

	visible = true


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key_ev := event as InputEventKey
		var idx := -1
		if key_ev.keycode == KEY_1:
			idx = 0
		elif key_ev.keycode == KEY_2:
			idx = 1
		elif key_ev.keycode == KEY_3:
			idx = 2
		if idx >= 0 and idx < _choices.size():
			get_viewport().set_input_as_handled()
			_pick(idx)


func _build_card(index: int, choice: Dictionary) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(235, 250)
	btn.focus_mode = Control.FOCUS_NONE

	var accent: Color = choice.get("accent", Color(0.8, 0.35, 0.95, 1.0))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.08, 0.06, 0.14, 0.96)
	normal.border_color = Color(accent.r, accent.g, accent.b, 0.75)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(8)
	normal.set_content_margin_all(14)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.14, 0.1, 0.24, 0.98)
	hover.border_color = accent

	btn.add_theme_stylebox_override(&"normal", normal)
	btn.add_theme_stylebox_override(&"hover", hover)
	btn.add_theme_stylebox_override(&"pressed", hover)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override(&"margin_left", 14)
	margin.add_theme_constant_override(&"margin_right", 14)
	margin.add_theme_constant_override(&"margin_top", 14)
	margin.add_theme_constant_override(&"margin_bottom", 14)
	btn.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 8)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(vbox)

	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(top_row)

	var badge := Label.new()
	badge.text = str(choice.get("badge", "SEAL"))
	badge.add_theme_font_size_override(&"font_size", 11)
	badge.add_theme_color_override(&"font_color", accent)
	badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(badge)

	var hotkey := Label.new()
	hotkey.text = "[%d]" % (index + 1)
	hotkey.add_theme_font_size_override(&"font_size", 12)
	hotkey.add_theme_color_override(&"font_color", Color(0.75, 0.72, 0.85, 0.85))
	top_row.add_child(hotkey)

	var title := Label.new()
	title.text = str(choice.get("title", "Unknown"))
	title.add_theme_font_size_override(&"font_size", 19)
	title.add_theme_color_override(&"font_color", Color(0.97, 0.95, 1.0, 1.0))
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = str(choice.get("subtitle", ""))
	sub.add_theme_font_size_override(&"font_size", 13)
	sub.add_theme_color_override(&"font_color", Color(0.98, 0.82, 0.38, 1.0))
	vbox.add_child(sub)

	var sep := HSeparator.new()
	sep.modulate = Color(accent.r, accent.g, accent.b, 0.4)
	vbox.add_child(sep)

	var desc := Label.new()
	desc.text = str(choice.get("description", ""))
	desc.add_theme_font_size_override(&"font_size", 14)
	desc.add_theme_color_override(&"font_color", Color(0.84, 0.82, 0.92, 1.0))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(desc)

	btn.pressed.connect(_pick.bind(index))
	return btn


func _pick(index: int) -> void:
	if index < 0 or index >= _choices.size():
		return
	var chosen: Dictionary = _choices[index]
	visible = false
	_choices.clear()
	choice_selected.emit(chosen)
