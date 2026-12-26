extends Control

signal closed()

@onready var card_panel: PanelContainer = $Center/CardPanel
@onready var portrait: TextureRect = $Center/CardPanel/Margin/VBox/HeaderRow/PortraitFrame/Portrait
@onready var rank_label: Label = $Center/CardPanel/Margin/VBox/HeaderRow/InfoCol/RankLabel
@onready var level_label: Label = $Center/CardPanel/Margin/VBox/HeaderRow/InfoCol/LevelLabel
@onready var xp_bar: ProgressBar = $Center/CardPanel/Margin/VBox/XPBox/XPBar
@onready var xp_label: Label = $Center/CardPanel/Margin/VBox/XPBox/XPLabel
@onready var details_label: Label = $Center/CardPanel/Margin/VBox/DetailsLabel
@onready var close_button: Button = $Center/CardPanel/Margin/VBox/CloseButton


func _ready() -> void:
	visible = false
	close_button.pressed.connect(_close)
	PlayerProgress.progress_changed.connect(refresh)
	_refresh_portrait()


func _refresh_portrait() -> void:
	var sheet_path := PlayerProgress.get_selected_mc_sheet_path()
	var tex := load(sheet_path) as Texture2D
	if tex == null or tex.get_width() < 256:
		var img := Image.load_from_file(ProjectSettings.globalize_path(sheet_path))
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	if tex != null:
		var fw: int = maxi(1, tex.get_width() / 4)
		var fh: int = fw if tex.get_height() >= fw * 6 else maxi(1, tex.get_height() / 2)
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(0, 0, fw, fh)
		portrait.texture = atlas


func open_card() -> void:
	refresh()
	visible = true
	close_button.grab_focus()


func refresh() -> void:
	_refresh_portrait()
	var rank := PlayerProgress.get_guild_rank_info()
	var col: Color = rank["color"]
	var lvl := PlayerProgress.guild_level
	var max_lvl := PlayerProgress.MAX_GUILD_LEVEL

	rank_label.text = "%s · %s" % [rank["code"], rank["title"]]
	rank_label.add_theme_color_override(&"font_color", col)
	level_label.text = "KARTU GUILD LEVEL %d / %d" % [lvl, max_lvl]

	if lvl >= max_lvl:
		xp_bar.max_value = 1
		xp_bar.value = 1
		xp_label.text = "MAX GUILD RANK"
	else:
		var req := PlayerProgress.get_guild_xp_required(lvl)
		xp_bar.max_value = req
		xp_bar.value = PlayerProgress.guild_xp
		xp_label.text = "Guild XP: %d / %d" % [PlayerProgress.guild_xp, req]

	var style := card_panel.get_theme_stylebox(&"panel").duplicate() as StyleBoxFlat
	if style != null:
		style.border_color = col
		card_panel.add_theme_stylebox_override(&"panel", style)

	details_label.text = (
		"Pemegang Kartu: %s (Shrine Exorcist)\n"
		+ "Akses Gerbang Dungeon: Level 1 – Level %d\n"
		+ "Kekayaan Kerajaan: %d Gold\n"
		+ "Senjata Terpasang: %s\n"
		+ "Enhance Tempa: Weapon +%d | Armor +%d | Boots +%d"
	) % [
		PlayerProgress.get_selected_mc_name(),
		PlayerProgress.max_unlocked_stage(),
		PlayerProgress.gold,
		String(PlayerProgress.equipped_weapon_id).capitalize(),
		PlayerProgress.enhance_weapon,
		PlayerProgress.enhance_armor,
		PlayerProgress.enhance_boots,
	]


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"guild_card"):
		_close()
		get_viewport().set_input_as_handled()


func _close() -> void:
	visible = false
	closed.emit()
