extends Control

signal dialogue_closed()

const NocturneUI := preload("res://ui/nocturne_ui.gd")
const NocturneLoc := preload("res://ui/nocturne_loc.gd")
const DIALOGUE_PATH := "res://data/dialogue/kingdom_npcs.json"

@onready var dimmer: ColorRect = $Dimmer
@onready var bottom_fade: TextureRect = $BottomFade
@onready var panel: PanelContainer = $BottomCenter/Panel
@onready var line_label: Label = $BottomCenter/Panel/Margin/ContentRow/LineWrap/LineLabel
@onready var column_divider: ColorRect = $BottomCenter/Panel/Margin/ContentRow/ColumnDivider
@onready var choices_box: VBoxContainer = $BottomCenter/Panel/Margin/ContentRow/ChoicesBox
@onready var nameplate_tab: PanelContainer = $NameplateTab
@onready var diamond_label: Label = $NameplateTab/Row/Diamond
@onready var speaker_label: Label = $NameplateTab/Row/SpeakerLabel
@onready var role_sep: Label = $NameplateTab/Row/RoleSep
@onready var role_label: Label = $NameplateTab/Row/RoleLabel

var _all_graphs: Dictionary = {}
var _active_graph: Dictionary = {}
var _active_node_id: String = ""
var _fallback_btn: Button = null
var _fallback_is_close: bool = false


func _ready() -> void:
	visible = false
	_apply_theme()
	panel.resized.connect(_sync_nameplate_position)
	panel.item_rect_changed.connect(_sync_nameplate_position)
	if get_viewport() != null:
		get_viewport().size_changed.connect(_sync_nameplate_position)
	EventBus.language_changed.connect(_on_language_changed)

	var file := FileAccess.open(DIALOGUE_PATH, FileAccess.READ)
	if file != null:
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if parsed is Dictionary:
			_all_graphs = parsed as Dictionary


func _apply_theme() -> void:
	theme = NocturneUI.get_theme()
	dimmer.color = Color(0.02, 0.015, 0.04, 0.14)

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.56, 1.0])
	grad.colors = PackedColorArray([
		Color(0.0, 0.0, 0.0, 0.0),
		Color(0.025, 0.02, 0.04, 0.10),
		Color(0.025, 0.02, 0.04, 0.68),
	])
	var ftex := GradientTexture2D.new()
	ftex.gradient = grad
	ftex.fill = GradientTexture2D.FILL_LINEAR
	ftex.fill_from = Vector2(0.5, 0.0)
	ftex.fill_to = Vector2(0.5, 1.0)
	ftex.width = 8
	ftex.height = 128
	bottom_fade.texture = ftex

	panel.add_theme_stylebox_override(
		&"panel",
		NocturneUI.make_vellum_style(
			Color(0.075, 0.065, 0.102, 0.96),
			NocturneUI.BRASS_BORDER,
			0,
			0
		)
	)
	NocturneUI.attach_corner_brackets(panel, NocturneUI.BRASS, 14.0, 6.0, 1.4, true)
	column_divider.color = NocturneUI.BRASS_HAIRLINE

	var tab_style := NocturneUI.make_flat_style(
		Color(0.065, 0.056, 0.092, 0.99),
		NocturneUI.BRASS_BORDER,
		1,
		0,
		14,
		5
	)
	tab_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	tab_style.shadow_size = 10
	tab_style.shadow_offset = Vector2(0, 4)
	nameplate_tab.add_theme_stylebox_override(&"panel", tab_style)

	NocturneUI.apply_font(diamond_label, NocturneUI.font_display(), 11, NocturneUI.BRASS_BRIGHT)
	NocturneUI.apply_font(speaker_label, NocturneUI.font_display(), 14, NocturneUI.BRASS_BRIGHT)
	NocturneUI.apply_font(role_sep, NocturneUI.font_body(), 13, NocturneUI.BRASS_MUTED)
	NocturneUI.apply_font(role_label, NocturneUI.font_body(), 13, NocturneUI.BONE_MUTED)
	NocturneUI.apply_font(line_label, NocturneUI.font_body(), 15, NocturneUI.BONE)


func start_dialogue(dialogue_id: String) -> void:
	if not _all_graphs.has(dialogue_id):
		dialogue_closed.emit()
		return
	var entry: Variant = _all_graphs[dialogue_id]
	if not (entry is Dictionary):
		dialogue_closed.emit()
		return
	_active_graph = entry as Dictionary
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
	var nodes_raw: Variant = _active_graph.get("nodes", {})
	if not (nodes_raw is Dictionary):
		_close()
		return
	var nodes: Dictionary = nodes_raw as Dictionary
	if not nodes.has(node_id):
		_close()
		return

	var node_raw: Variant = nodes[node_id]
	if not (node_raw is Dictionary):
		_close()
		return
	var node: Dictionary = node_raw as Dictionary
	if bool(node.get("end", false)):
		_close()
		return
	_active_node_id = node_id

	var use_en := NocturneLoc.get_locale() == NocturneLoc.LOCALE_EN
	var speaker := str(node.get("speaker_en", node.get("speaker", "NPC"))) if use_en else str(node.get("speaker", "NPC"))
	var role := str(node.get("role_en", node.get("role", ""))) if use_en else str(node.get("role", ""))
	speaker_label.text = speaker.to_upper()
	var has_role := not role.is_empty()
	role_sep.visible = has_role
	role_label.visible = has_role
	role_label.text = role
	line_label.text = str(node.get("line_en", node.get("line", ""))) if use_en else str(node.get("line", ""))

	for child: Node in choices_box.get_children():
		choices_box.remove_child(child)
		child.queue_free()
	_fallback_btn = null
	_fallback_is_close = false

	var first_btn: Button = null
	if node.has("choices") and node["choices"] is Array:
		var choices: Array = node["choices"] as Array
		for i: int in choices.size():
			var choice_raw: Variant = choices[i]
			if not (choice_raw is Dictionary):
				continue
			var choice: Dictionary = choice_raw as Dictionary
			var text := str(choice.get("text_en", choice.get("text", "..."))) if use_en else str(choice.get("text", "..."))
			var target := str(choice.get("to", "end"))
			var is_last := i == choices.size() - 1
			var btn := _make_choice_button(text, target, not is_last)
			choices_box.add_child(btn)
			if first_btn == null:
				first_btn = btn
	else:
		var next_id := str(node.get("next", "end"))
		_fallback_is_close = (next_id == "end")
		var fallback_text := NocturneLoc.t("dlg_close") if _fallback_is_close else NocturneLoc.t("dlg_continue")
		var btn := _make_choice_button(fallback_text, next_id, false)
		_fallback_btn = btn
		choices_box.add_child(btn)
		first_btn = btn

	nameplate_tab.reset_size()
	call_deferred(&"_sync_nameplate_position")
	if first_btn != null:
		first_btn.call_deferred(&"grab_focus")


func _make_choice_button(label_text: String, target_id: String, show_rule: bool) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.focus_mode = Control.FOCUS_ALL
	NocturneUI.style_frameless_menu_button(btn, 13, show_rule)
	NocturneUI.apply_font(btn, NocturneUI.font_body_semibold(), 13)
	for state_key: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		var sb := btn.get_theme_stylebox(state_key) as StyleBoxFlat
		if sb != null:
			sb.content_margin_top = 8
			sb.content_margin_bottom = 8
	btn.pressed.connect(_show_node.bind(target_id))
	return btn


func _sync_nameplate_position() -> void:
	if not visible or not is_instance_valid(panel) or not is_instance_valid(nameplate_tab):
		return
	var panel_pos := panel.global_position - global_position
	var tab_h := nameplate_tab.get_combined_minimum_size().y
	nameplate_tab.size = nameplate_tab.get_combined_minimum_size()
	nameplate_tab.position = Vector2(panel_pos.x + 30.0, panel_pos.y - tab_h * 0.54)


func _on_language_changed(_locale: String) -> void:
	if visible and not _active_node_id.is_empty():
		_show_node(_active_node_id)
		return
	if _fallback_btn != null and is_instance_valid(_fallback_btn):
		var raw_label := NocturneLoc.t("dlg_close") if _fallback_is_close else NocturneLoc.t("dlg_continue")
		_fallback_btn.set_meta(&"raw_label", raw_label)
		var active := _fallback_btn.has_focus() or _fallback_btn.is_hovered()
		_fallback_btn.text = ("◆  " if active else "◇  ") + raw_label
		_fallback_btn.add_theme_color_override(&"font_color", NocturneUI.BRASS_BRIGHT if active else NocturneUI.BONE_MUTED)


func _close() -> void:
	visible = false
	_active_graph = {}
	_active_node_id = ""
	_fallback_btn = null
	_fallback_is_close = false
	dialogue_closed.emit()
