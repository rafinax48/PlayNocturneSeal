extends Control

@onready var resume_button: Button = $CenterContainer/Panel/Margin/VBox/ResumeButton
@onready var mute_button: Button = $CenterContainer/Panel/Margin/VBox/MuteButton
@onready var restart_button: Button = $CenterContainer/Panel/Margin/VBox/RestartButton
@onready var lobby_button: Button = $CenterContainer/Panel/Margin/VBox/LobbyButton
@onready var main_menu_button: Button = $CenterContainer/Panel/Margin/VBox/MainMenuButton


var _previous_state: GameManager.GameState = GameManager.GameState.PLAYING


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	resume_button.pressed.connect(_on_resume_pressed)
	mute_button.pressed.connect(_on_mute_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	lobby_button.pressed.connect(_on_lobby_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	_sync_mute_label()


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


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		if GameManager.state == GameManager.GameState.PLAYING or GameManager.state == GameManager.GameState.LOBBY:
			if _has_open_sibling_modal():
				return
			_previous_state = GameManager.state
			visible = true
			restart_button.visible = _previous_state == GameManager.GameState.PLAYING
			lobby_button.visible = _previous_state == GameManager.GameState.PLAYING
			_sync_mute_label()
			GameManager.set_state(GameManager.GameState.PAUSED)
			resume_button.grab_focus()
			get_viewport().set_input_as_handled()
		elif GameManager.state == GameManager.GameState.PAUSED:
			_on_resume_pressed()
			get_viewport().set_input_as_handled()


func _sync_mute_label() -> void:
	mute_button.text = "Audio: MUTED" if AudioManager.is_muted else "Audio: ON"


func _on_resume_pressed() -> void:
	visible = false
	GameManager.set_state(_previous_state)


func _on_mute_pressed() -> void:
	AudioManager.toggle_mute()
	_sync_mute_label()


func _on_restart_pressed() -> void:
	visible = false
	GameManager.restart_run()


func _on_lobby_pressed() -> void:
	visible = false
	GameManager.go_to_lobby()


func _on_main_menu_pressed() -> void:
	visible = false
	GameManager.go_to_main_menu()
