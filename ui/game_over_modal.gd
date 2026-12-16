extends Control

@onready var stats_label: Label = $CenterContainer/Panel/Margin/VBox/StatsLabel
@onready var retry_button: Button = $CenterContainer/Panel/Margin/VBox/RetryButton
@onready var lobby_button: Button = $CenterContainer/Panel/Margin/VBox/LobbyButton
@onready var main_menu_button: Button = $CenterContainer/Panel/Margin/VBox/MainMenuButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	retry_button.pressed.connect(_on_retry_pressed)
	lobby_button.pressed.connect(_on_lobby_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	GameManager.state_changed.connect(_on_state_changed)


func _on_state_changed(new_state: GameManager.GameState) -> void:
	if new_state != GameManager.GameState.GAME_OVER:
		visible = false
		return

	var total := int(GameManager.elapsed_time)
	var mins := total / 60
	var secs := total % 60
	var lvl := 1
	if GameManager.player != null and is_instance_valid(GameManager.player):
		lvl = int(GameManager.player.get(&"level"))

	stats_label.text = "Survived: %02d:%02d\nLevel Reached: %d\nFiends Exorcised: %d\nGold Earned: +%d G" % [
		mins,
		secs,
		lvl,
		GameManager.kill_count,
		GameManager.last_run_gold,
	]
	visible = true
	retry_button.grab_focus()


func _on_retry_pressed() -> void:
	visible = false
	GameManager.restart_run()


func _on_lobby_pressed() -> void:
	visible = false
	GameManager.go_to_lobby()


func _on_main_menu_pressed() -> void:
	visible = false
	GameManager.go_to_main_menu()
