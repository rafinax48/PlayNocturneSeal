extends Control

@onready var title_label: Label = $CenterContainer/Panel/Margin/VBox/Title
@onready var subtitle_label: Label = $CenterContainer/Panel/Margin/VBox/Subtitle
@onready var stats_label: Label = $CenterContainer/Panel/Margin/VBox/StatsLabel
@onready var next_button: Button = $CenterContainer/Panel/Margin/VBox/NextButton
@onready var replay_button: Button = $CenterContainer/Panel/Margin/VBox/ReplayButton
@onready var lobby_button: Button = $CenterContainer/Panel/Margin/VBox/LobbyButton
@onready var menu_button: Button = $CenterContainer/Panel/Margin/VBox/MainMenuButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	next_button.pressed.connect(_on_next_pressed)
	replay_button.pressed.connect(_on_replay_pressed)
	lobby_button.pressed.connect(_on_lobby_pressed)
	menu_button.pressed.connect(_on_menu_pressed)
	GameManager.state_changed.connect(_on_state_changed)


func _on_state_changed(new_state: GameManager.GameState) -> void:
	if new_state != GameManager.GameState.STAGE_CLEAR:
		visible = false
		return

	var stg := GameManager.get_current_stage()
	var stg_num := GameManager.current_stage_number
	var is_final := stg_num >= GameManager.TOTAL_STAGES

	title_label.text = "ALL 10 SEALS PURGED!" if is_final else ("LEVEL %d CLEARED!" % stg_num)
	subtitle_label.text = stg.stage_name if stg != null else ""

	var lvl := 1
	if GameManager.player != null and is_instance_valid(GameManager.player):
		lvl = int(GameManager.player.get(&"level"))

	var total := int(GameManager.elapsed_time)
	stats_label.text = "Time: %02d:%02d\nLevel Reached: %d\nFiends Exorcised: %d\nGold Earned: +%d G" % [
		total / 60,
		total % 60,
		lvl,
		GameManager.kill_count,
		GameManager.last_run_gold,
	]

	next_button.visible = not is_final
	if not is_final:
		next_button.text = "Next: Level %d" % (stg_num + 1)
		next_button.grab_focus()
	else:
		lobby_button.grab_focus()

	visible = true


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
