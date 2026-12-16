extends Control

signal guild_card_requested()

@onready var town_title: Label = $TopMargin/TopBar/LeftPanel/LeftCol/TownTitle
@onready var mission_label: Label = $TopMargin/TopBar/LeftPanel/LeftCol/MissionLabel
@onready var gold_label: Label = $TopMargin/TopBar/RightPanel/RightCol/StatsRow/GoldLabel
@onready var guild_label: Label = $TopMargin/TopBar/RightPanel/RightCol/StatsRow/GuildLabel
@onready var card_button: Button = $TopMargin/TopBar/RightPanel/RightCol/BtnRow/CardButton
@onready var mute_button: Button = $TopMargin/TopBar/RightPanel/RightCol/BtnRow/MuteButton


func _ready() -> void:
	PlayerProgress.progress_changed.connect(_refresh)
	card_button.pressed.connect(func() -> void: guild_card_requested.emit())
	mute_button.pressed.connect(_on_mute_pressed)
	_refresh()


func set_location_title(title_text: String) -> void:
	if town_title != null:
		town_title.text = title_text


func _refresh() -> void:
	gold_label.text = "Gold: %d G" % PlayerProgress.gold

	var rank := PlayerProgress.get_guild_rank_info()
	guild_label.text = "Kartu Guild: %s · Lv.%d" % [rank["code"], PlayerProgress.guild_level]
	guild_label.add_theme_color_override(&"font_color", rank["color"] as Color)

	if PlayerProgress.active_mission.is_empty():
		mission_label.text = "Misi Aktif: Belum ada (Kunjungi Guildmaster di timur laut)"
		mission_label.add_theme_color_override(&"font_color", Color(0.75, 0.72, 0.86, 0.9))
	else:
		var m := PlayerProgress.active_mission
		var prog: int = int(m.get("progress", 0))
		var goal: int = int(m.get("goal", 1))
		if prog >= goal:
			mission_label.text = "Misi SELESAI: %s — Klaim upah di Guild!" % m.get("title", "")
			mission_label.add_theme_color_override(&"font_color", Color(0.45, 0.98, 0.64, 1.0))
		else:
			mission_label.text = "Misi: %s (%d / %d) · Upah %d G" % [
				m.get("title", ""),
				prog,
				goal,
				int(m.get("reward_gold", 0)),
			]
			mission_label.add_theme_color_override(&"font_color", Color(0.98, 0.84, 0.44, 1.0))

	mute_button.text = "Audio: MUTED" if AudioManager.is_muted else "Audio: ON"


func _on_mute_pressed() -> void:
	AudioManager.toggle_mute()
	_refresh()
