extends Control

const NocturneUI := preload("res://ui/nocturne_ui.gd")
const NocturneLoc := preload("res://ui/nocturne_loc.gd")

@onready var backdrop: ColorRect = $Backdrop
@onready var center_container: CenterContainer = $CenterContainer
@onready var top_rule_slot: CenterContainer = $CenterContainer/Column/TopRuleSlot
@onready var title_label: Label = $CenterContainer/Column/Title
@onready var bottom_rule_slot: CenterContainer = $CenterContainer/Column/BottomRuleSlot
@onready var resume_button: Button = $CenterContainer/Column/MenuStack/ResumeButton
@onready var settings_button: Button = $CenterContainer/Column/MenuStack/SettingsButton
@onready var restart_button: Button = $CenterContainer/Column/MenuStack/RestartButton
@onready var lobby_button: Button = $CenterContainer/Column/MenuStack/LobbyButton
@onready var main_menu_button: Button = $CenterContainer/Column/MenuStack/MainMenuButton
@onready var hint_label: Label = $CenterContainer/Column/HintLabel
@onready var settings_modal: Control = $SettingsModal

var _previous_state: GameManager.GameState = GameManager.GameState.PLAYING


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = NocturneUI.get_theme()
	visible = false
	settings_modal.visible = false

	_apply_nocturne_styling()

	resume_button.pressed.connect(_on_resume_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	lobby_button.pressed.connect(_on_lobby_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	settings_modal.closed.connect(_on_settings_closed)
	EventBus.language_changed.connect(_on_language_changed)


func _apply_nocturne_styling() -> void:
	backdrop.color = NocturneUI.SCRIM
	_replace_with_child(top_rule_slot, NocturneUI.make_ornate_header_rule(400.0, NocturneUI.BRASS))
	_replace_with_child(bottom_rule_slot, NocturneUI.make_ornate_header_rule(400.0, NocturneUI.BRASS))
	NocturneUI.apply_font(title_label, NocturneUI.font_display(), 34, NocturneUI.BONE)
	title_label.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
	title_label.add_theme_constant_override(&"shadow_offset_y", 2)
	title_label.add_theme_constant_override(&"shadow_outline_size", 4)

	NocturneUI.style_frameless_menu_button(resume_button, 15, true)
	NocturneUI.style_frameless_menu_button(settings_button, 15, true)
	NocturneUI.style_frameless_menu_button(restart_button, 15, true)
	NocturneUI.style_frameless_menu_button(lobby_button, 15, true)
	NocturneUI.style_frameless_menu_button(main_menu_button, 15, false)

	NocturneUI.apply_font(hint_label, NocturneUI.font_mono(), 10, NocturneUI.BONE_DIM)
	_apply_localized_text()


func _apply_localized_text() -> void:
	title_label.text = NocturneLoc.t("pause_title")
	hint_label.text = NocturneLoc.t("pause_hint")
	resume_button.set_meta(&"raw_label", NocturneLoc.t("pause_resume"))
	settings_button.set_meta(&"raw_label", NocturneLoc.t("pause_settings"))
	restart_button.set_meta(&"raw_label", NocturneLoc.t("pause_restart"))
	lobby_button.set_meta(&"raw_label", NocturneLoc.t("pause_lobby"))
	main_menu_button.set_meta(&"raw_label", NocturneLoc.t("pause_menu"))
	_refresh_menu_diamonds()


func _on_language_changed(_locale: String) -> void:
	_apply_localized_text()


func _replace_with_child(container: Control, child: Control) -> void:
	for existing in container.get_children():
		existing.queue_free()
	container.add_child(child)


func _has_open_sibling_modal() -> bool:
	var p := get_parent()
	if p == null:
		return false
	for sibling in p.get_children():
		if sibling == self or sibling.name in [&"HUD", &"LobbyHUD", &"Vignette", &"FadeRect"]:
			continue
		if sibling is Control and (sibling as Control).visible:
			return true
	return false


func _refresh_menu_diamonds() -> void:
	for btn: Button in [resume_button, settings_button, restart_button, lobby_button, main_menu_button]:
		var raw: String = str(btn.get_meta(&"raw_label", btn.text))
		var active: bool = btn.has_focus() or btn.is_hovered()
		btn.text = ("◆  " if active else "◇  ") + raw
		btn.add_theme_color_override(&"font_color", NocturneUI.BRASS_BRIGHT if active else NocturneUI.BONE_MUTED)


func _unhandled_input(event: InputEvent) -> void:
	if settings_modal != null and settings_modal.visible:
		return
	if event.is_action_pressed(&"pause"):
		if GameManager.state == GameManager.GameState.PLAYING or GameManager.state == GameManager.GameState.LOBBY:
			if _has_open_sibling_modal():
				return
			_previous_state = GameManager.state
			visible = true
			center_container.visible = true
			settings_modal.visible = false
			restart_button.visible = _previous_state == GameManager.GameState.PLAYING
			lobby_button.visible = _previous_state == GameManager.GameState.PLAYING
			GameManager.set_state(GameManager.GameState.PAUSED)
			resume_button.grab_focus()
			_refresh_menu_diamonds()
			get_viewport().set_input_as_handled()
		elif GameManager.state == GameManager.GameState.PAUSED:
			_on_resume_pressed()
			get_viewport().set_input_as_handled()


func _close_pause_view() -> void:
	settings_modal.visible = false
	center_container.visible = true
	visible = false


func _on_resume_pressed() -> void:
	_close_pause_view()
	GameManager.set_state(_previous_state)


func _on_settings_pressed() -> void:
	center_container.visible = false
	settings_modal.open_settings()


func _on_settings_closed() -> void:
	if not visible:
		return
	center_container.visible = true
	settings_button.grab_focus()
	_refresh_menu_diamonds()


func _on_restart_pressed() -> void:
	_close_pause_view()
	GameManager.restart_run()


func _on_lobby_pressed() -> void:
	_close_pause_view()
	GameManager.go_to_lobby()


func _on_main_menu_pressed() -> void:
	_close_pause_view()
	GameManager.go_to_main_menu()
