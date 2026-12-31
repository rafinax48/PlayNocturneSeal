extends Control

const NocturneUI := preload("res://ui/nocturne_ui.gd")
const NocturneLoc := preload("res://ui/nocturne_loc.gd")

@onready var backdrop: ColorRect = $Backdrop
@onready var panel: PanelContainer = $CenterContainer/Panel
@onready var emblem_slot: CenterContainer = $CenterContainer/Panel/Margin/VBox/EmblemSlot
@onready var title_label: Label = $CenterContainer/Panel/Margin/VBox/Title
@onready var subtitle_label: Label = $CenterContainer/Panel/Margin/VBox/Subtitle
@onready var header_rule_slot: CenterContainer = $CenterContainer/Panel/Margin/VBox/HeaderRuleSlot
@onready var ledger_box: VBoxContainer = $CenterContainer/Panel/Margin/VBox/LedgerBox
@onready var next_button: Button = $CenterContainer/Panel/Margin/VBox/ActionsBox/NextButton
@onready var replay_button: Button = $CenterContainer/Panel/Margin/VBox/ActionsBox/ReplayButton
@onready var lobby_button: Button = $CenterContainer/Panel/Margin/VBox/ActionsBox/LobbyButton
@onready var menu_button: Button = $CenterContainer/Panel/Margin/VBox/ActionsBox/MainMenuButton

var _time_key: Label = null
var _level_key: Label = null
var _kills_key: Label = null
var _gold_key: Label = null
var _time_value: Label = null
var _level_value: Label = null
var _kills_value: Label = null
var _gold_value: Label = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_apply_theme()
	_build_ledger()
	_refresh_locale()
	next_button.pressed.connect(_on_next_pressed)
	replay_button.pressed.connect(_on_replay_pressed)
	lobby_button.pressed.connect(_on_lobby_pressed)
	menu_button.pressed.connect(_on_menu_pressed)
	GameManager.state_changed.connect(_on_state_changed)
	EventBus.language_changed.connect(_on_language_changed)


func _apply_theme() -> void:
	theme = NocturneUI.get_theme()
	backdrop.color = NocturneUI.SCRIM
	panel.add_theme_stylebox_override(
		&"panel",
		NocturneUI.make_vellum_style(
			Color(0.086, 0.075, 0.114, 0.97),
			NocturneUI.BRASS_BORDER,
			0,
			0
		)
	)
	NocturneUI.attach_corner_brackets(panel, NocturneUI.BRASS, 16.0, 7.0, 1.4, true)

	emblem_slot.add_child(NocturneUI.make_seal_emblem(48.0, &"intact"))
	NocturneUI.apply_font(title_label, NocturneUI.font_display(), 26, NocturneUI.BRASS_BRIGHT)
	NocturneUI.apply_font(subtitle_label, NocturneUI.font_body(), 14, NocturneUI.BONE_MUTED)
	header_rule_slot.add_child(NocturneUI.make_ornate_header_rule(360.0, NocturneUI.BRASS))

	NocturneUI.style_frameless_menu_button(next_button, 14, true)
	NocturneUI.style_frameless_menu_button(replay_button, 14, true)
	NocturneUI.style_frameless_menu_button(lobby_button, 14, true)
	NocturneUI.style_frameless_menu_button(menu_button, 14, false)
	for btn: Button in [next_button, replay_button, lobby_button, menu_button]:
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _build_ledger() -> void:
	for child: Node in ledger_box.get_children():
		child.queue_free()

	ledger_box.add_child(NocturneUI.make_hairline(NocturneUI.BRASS_HAIRLINE))
	var r_time := _add_ledger_row(NocturneLoc.t("sc_time"), "00:00", NocturneUI.BONE)
	_time_key = r_time[0]
	_time_value = r_time[1]
	ledger_box.add_child(NocturneUI.make_hairline(NocturneUI.BRASS_HAIRLINE))
	var r_lvl := _add_ledger_row(NocturneLoc.t("sc_level"), "1", NocturneUI.BONE)
	_level_key = r_lvl[0]
	_level_value = r_lvl[1]
	ledger_box.add_child(NocturneUI.make_hairline(NocturneUI.BRASS_HAIRLINE))
	var r_kills := _add_ledger_row(NocturneLoc.t("sc_exorcised"), "0", NocturneUI.BONE)
	_kills_key = r_kills[0]
	_kills_value = r_kills[1]
	ledger_box.add_child(NocturneUI.make_hairline(NocturneUI.BRASS_HAIRLINE))
	var r_gold := _add_ledger_row(NocturneLoc.t("sc_gold"), "+0 G", NocturneUI.BRASS)
	_gold_key = r_gold[0]
	_gold_value = r_gold[1]
	ledger_box.add_child(NocturneUI.make_hairline(NocturneUI.BRASS_HAIRLINE))


func _add_ledger_row(label_text: String, initial_value: String, value_color: Color) -> Array[Label]:
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override(&"margin_left", 6)
	pad.add_theme_constant_override(&"margin_right", 6)
	pad.add_theme_constant_override(&"margin_top", 8)
	pad.add_theme_constant_override(&"margin_bottom", 8)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 12)

	var key_lbl := Label.new()
	key_lbl.text = label_text
	key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	NocturneUI.apply_font(key_lbl, NocturneUI.font_body(), 14, NocturneUI.BONE_MUTED)

	var val_lbl := Label.new()
	val_lbl.text = initial_value
	val_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	NocturneUI.apply_font(val_lbl, NocturneUI.font_mono(), 15, value_color)

	row.add_child(key_lbl)
	row.add_child(val_lbl)
	pad.add_child(row)
	ledger_box.add_child(pad)
	return [key_lbl, val_lbl]


func _on_language_changed(_locale: String) -> void:
	_refresh_locale()


func _refresh_locale() -> void:
	var stg_num := GameManager.current_stage_number
	var is_final := stg_num >= GameManager.TOTAL_STAGES
	title_label.text = NocturneLoc.t("sc_all_cleared") if is_final else NocturneLoc.tf("sc_cleared", [stg_num])
	if _time_key != null:
		_time_key.text = NocturneLoc.t("sc_time")
	if _level_key != null:
		_level_key.text = NocturneLoc.t("sc_level")
	if _kills_key != null:
		_kills_key.text = NocturneLoc.t("sc_exorcised")
	if _gold_key != null:
		_gold_key.text = NocturneLoc.t("sc_gold")
	if not is_final:
		_set_diamond_button_label(next_button, NocturneLoc.tf("sc_next", [stg_num + 1]))
	_set_diamond_button_label(replay_button, NocturneLoc.t("sc_replay"))
	_set_diamond_button_label(lobby_button, NocturneLoc.t("return_capital"))
	_set_diamond_button_label(menu_button, NocturneLoc.t("return_menu"))


func _set_diamond_button_label(btn: Button, raw_label: String) -> void:
	btn.set_meta(&"raw_label", raw_label)
	var active := btn.has_focus() or btn.is_hovered()
	btn.text = ("◆  " if active else "◇  ") + raw_label
	btn.add_theme_color_override(&"font_color", NocturneUI.BRASS_BRIGHT if active else NocturneUI.BONE_MUTED)


func _on_state_changed(new_state: GameManager.GameState) -> void:
	if new_state != GameManager.GameState.STAGE_CLEAR:
		visible = false
		return

	var stg := GameManager.get_current_stage()
	var stg_num := GameManager.current_stage_number
	var is_final := stg_num >= GameManager.TOTAL_STAGES

	_refresh_locale()
	var stage_name := stg.stage_name if stg != null else ""
	subtitle_label.text = stage_name
	subtitle_label.visible = not stage_name.is_empty()

	var lvl := 1
	if GameManager.player != null and is_instance_valid(GameManager.player):
		lvl = int(GameManager.player.get(&"level"))

	var total := int(GameManager.elapsed_time)
	_time_value.text = "%02d:%02d" % [total / 60, total % 60]
	_level_value.text = "%d" % lvl
	_kills_value.text = "%d" % GameManager.kill_count
	_gold_value.text = "+%d G" % GameManager.last_run_gold

	next_button.visible = not is_final
	visible = true
	if not is_final:
		next_button.grab_focus()
	else:
		lobby_button.grab_focus()


func _on_next_pressed() -> void:
	visible = false
	GameManager.next_stage()


func _on_replay_pressed() -> void:
	visible = false
	GameManager.restart_run()


func _on_lobby_pressed() -> void:
	visible = false
	GameManager.go_to_lobby()


func _on_menu_pressed() -> void:
	visible = false
	GameManager.go_to_main_menu()
