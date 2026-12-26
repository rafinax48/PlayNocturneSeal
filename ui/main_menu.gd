extends Control

const CHARACTER_PATH := "res://data/characters/exorcist.tres"
const WEAPON_PATH := "res://data/weapons/ofuda_barrage.tres"
const MENU_BGM_PATH := "res://assets/audio/bgm/menu.wav"

@onready var main_margin: MarginContainer = $MainMargin
@onready var change_mc_button: Button = $ChangeMcButton
@onready var play_button: Button = $MainMargin/LayoutRow/LeftColumn/ButtonStack/PlayButton
@onready var stage_select_button: Button = $MainMargin/LayoutRow/LeftColumn/ButtonStack/StageSelectButton
@onready var controls_button: Button = $MainMargin/LayoutRow/LeftColumn/ButtonStack/ControlsButton
@onready var mute_button: Button = $MainMargin/LayoutRow/LeftColumn/ButtonStack/MuteButton
@onready var quit_button: Button = $MainMargin/LayoutRow/LeftColumn/ButtonStack/QuitButton
@onready var selected_stage_label: Label = $MainMargin/LayoutRow/LeftColumn/SelectedStageLabel

@onready var preview_sprite: TextureRect = $MainMargin/LayoutRow/RightColumn/CharacterCard/CardMargin/CardVBox/SpriteStage/PreviewSprite
@onready var char_name_label: Label = $MainMargin/LayoutRow/RightColumn/CharacterCard/CardMargin/CardVBox/CharNameLabel
@onready var char_title_label: Label = $MainMargin/LayoutRow/RightColumn/CharacterCard/CardMargin/CardVBox/CharTitleLabel
@onready var weapon_label: Label = $MainMargin/LayoutRow/RightColumn/CharacterCard/CardMargin/CardVBox/WeaponLabel
@onready var stats_label: Label = $MainMargin/LayoutRow/RightColumn/CharacterCard/CardMargin/CardVBox/StatsLabel

@onready var controls_overlay: Control = $ControlsOverlay
@onready var close_button: Button = $ControlsOverlay/Center/OverlayPanel/OverlayMargin/OverlayVBox/CloseButton

@onready var stage_overlay: Control = $StageSelectOverlay
@onready var stage_grid: GridContainer = $StageSelectOverlay/Center/StagePanel/StageMargin/StageVBox/StageScroll/StageGrid
@onready var stage_back_button: Button = $StageSelectOverlay/Center/StagePanel/StageMargin/StageVBox/StageBackButton

@onready var mc_select_overlay: Control = $McSelectOverlay
@onready var female_sprite: TextureRect = $McSelectOverlay/Center/SelectPanel/SelectMargin/SelectVBox/CardsRow/FemaleCard/Margin/VBox/SpriteBox/FemaleSprite
@onready var select_female_button: Button = $McSelectOverlay/Center/SelectPanel/SelectMargin/SelectVBox/CardsRow/FemaleCard/Margin/VBox/SelectFemaleButton
@onready var male_sprite: TextureRect = $McSelectOverlay/Center/SelectPanel/SelectMargin/SelectVBox/CardsRow/MaleCard/Margin/VBox/SpriteBox/MaleSprite
@onready var select_male_button: Button = $McSelectOverlay/Center/SelectPanel/SelectMargin/SelectVBox/CardsRow/MaleCard/Margin/VBox/SelectMaleButton

var _idle_frames: Array[AtlasTexture] = []
var _female_idle_frames: Array[AtlasTexture] = []
var _male_idle_frames: Array[AtlasTexture] = []
var _anim_timer: float = 0.0
var _frame_idx: int = 0


func _ready() -> void:
	GameManager.set_state(GameManager.GameState.MENU)
	AudioManager.play_music(MENU_BGM_PATH, 0.6)
	controls_overlay.visible = false
	stage_overlay.visible = false

	_style_button(play_button, Color(0.92, 0.22, 0.38, 1.0), Color(0.24, 0.08, 0.16, 0.96))
	_style_button(stage_select_button, Color(0.95, 0.72, 0.34, 1.0), Color(0.14, 0.10, 0.22, 0.95))
	_style_button(controls_button, Color(0.62, 0.34, 0.94, 1.0), Color(0.11, 0.08, 0.20, 0.94))
	_style_button(mute_button, Color(0.45, 0.78, 0.96, 1.0), Color(0.09, 0.08, 0.18, 0.94))
	_style_button(quit_button, Color(0.55, 0.48, 0.72, 0.9), Color(0.09, 0.07, 0.15, 0.92))
	_style_button(close_button, Color(0.75, 0.38, 0.98, 1.0), Color(0.14, 0.09, 0.24, 0.96))
	_style_button(stage_back_button, Color(0.75, 0.38, 0.98, 1.0), Color(0.14, 0.09, 0.24, 0.96))
	_style_button(select_female_button, Color(0.92, 0.28, 0.48, 1.0), Color(0.22, 0.08, 0.16, 0.96))
	_style_button(select_male_button, Color(0.45, 0.78, 0.96, 1.0), Color(0.09, 0.12, 0.22, 0.96))
	_style_button(change_mc_button, Color(0.75, 0.46, 0.98, 1.0), Color(0.11, 0.08, 0.20, 0.94))

	_populate_character_card()
	_setup_mc_select_previews()
	_setup_preview_frames()
	_sync_selected_stage()
	_sync_mute_label()

	play_button.pressed.connect(_on_play_pressed)
	stage_select_button.pressed.connect(_on_stage_select_pressed)
	controls_button.pressed.connect(_on_controls_pressed)
	mute_button.pressed.connect(_on_mute_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	close_button.pressed.connect(_on_close_controls_pressed)
	stage_back_button.pressed.connect(_on_close_stage_pressed)
	change_mc_button.pressed.connect(_on_change_mc_pressed)
	select_female_button.pressed.connect(_on_mc_selected.bind(PlayerProgress.MC_FEMALE))
	select_male_button.pressed.connect(_on_mc_selected.bind(PlayerProgress.MC_MALE))

	if PlayerProgress.has_selected_mc():
		mc_select_overlay.visible = false
		main_margin.visible = true
		change_mc_button.visible = true
		play_button.grab_focus()
	else:
		main_margin.visible = false
		change_mc_button.visible = false
		mc_select_overlay.visible = true
		select_female_button.grab_focus()

	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_anim_timer += delta
	if _anim_timer >= 1.0 / 6.0:
		_anim_timer -= 1.0 / 6.0
		_frame_idx += 1
		if not _idle_frames.is_empty():
			preview_sprite.texture = _idle_frames[_frame_idx % _idle_frames.size()]
		if mc_select_overlay.visible:
			if not _female_idle_frames.is_empty():
				female_sprite.texture = _female_idle_frames[_frame_idx % _female_idle_frames.size()]
			if not _male_idle_frames.is_empty():
				male_sprite.texture = _male_idle_frames[_frame_idx % _male_idle_frames.size()]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		if mc_select_overlay.visible and PlayerProgress.has_selected_mc():
			mc_select_overlay.visible = false
			main_margin.visible = true
			change_mc_button.visible = true
			play_button.grab_focus()
			get_viewport().set_input_as_handled()
		elif stage_overlay.visible:
			_on_close_stage_pressed()
			get_viewport().set_input_as_handled()
		elif controls_overlay.visible:
			_on_close_controls_pressed()
			get_viewport().set_input_as_handled()


func _sync_selected_stage() -> void:
	var rank := PlayerProgress.get_guild_rank_info()
	play_button.text = "ENTER ROYAL KINGDOM"
	selected_stage_label.text = "Guild Card: %s (Lv.%d)  ·  Gold: %d G  ·  Unlocked: Lv.1–%d" % [
		rank["code"],
		PlayerProgress.guild_level,
		PlayerProgress.gold,
		PlayerProgress.max_unlocked_stage(),
	]
	selected_stage_label.add_theme_color_override(&"font_color", rank["color"] as Color)


func _sync_mute_label() -> void:
	mute_button.text = "SOUND: MUTED" if AudioManager.is_muted else "SOUND: ON"


func _populate_character_card() -> void:
	var char_data := load(CHARACTER_PATH) as CharacterData
	var wpn_data := load(WEAPON_PATH) as WeaponData

	if char_data != null:
		char_name_label.text = PlayerProgress.get_selected_mc_name()
		char_title_label.text = char_data.title
		stats_label.text = "HP %d  |  SPD %d  |  CRIT %d%%" % [
			roundi(char_data.max_hp),
			roundi(char_data.move_speed),
			roundi(char_data.crit_chance * 100.0),
		]
	if wpn_data != null:
		weapon_label.text = "Starting Seal: %s" % wpn_data.display_name


func _load_texture_safe(res_path: String) -> Texture2D:
	var tex := load(res_path) as Texture2D
	if tex != null:
		return tex
	var img := Image.load_from_file(ProjectSettings.globalize_path(res_path))
	if img != null and not img.is_empty():
		return ImageTexture.create_from_image(img)
	return null


func _build_idle_frames(sheet_path: String) -> Array[AtlasTexture]:
	var frames: Array[AtlasTexture] = []
	var tex := _load_texture_safe(sheet_path)
	if tex == null:
		return frames
	var fw: int = maxi(1, tex.get_width() / 4)
	var fh: int = fw if tex.get_height() >= fw * 6 else maxi(1, tex.get_height() / 2)
	for col in 4:
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(col * fw, 0, fw, fh)
		frames.append(atlas)
	return frames


func _setup_mc_select_previews() -> void:
	_female_idle_frames = _build_idle_frames(PlayerProgress.MC_FEMALE_SHEET_PATH)
	_male_idle_frames = _build_idle_frames(PlayerProgress.MC_MALE_SHEET_PATH)
	if not _female_idle_frames.is_empty():
		female_sprite.texture = _female_idle_frames[0]
	if not _male_idle_frames.is_empty():
		male_sprite.texture = _male_idle_frames[0]


func _setup_preview_frames() -> void:
	_idle_frames = _build_idle_frames(PlayerProgress.get_selected_mc_sheet_path())
	if not _idle_frames.is_empty():
		preview_sprite.texture = _idle_frames[0]


func _on_change_mc_pressed() -> void:
	main_margin.visible = false
	change_mc_button.visible = false
	mc_select_overlay.visible = true
	if PlayerProgress.selected_mc == PlayerProgress.MC_MALE:
		select_male_button.grab_focus()
	else:
		select_female_button.grab_focus()


func _on_mc_selected(mc_id: String) -> void:
	PlayerProgress.set_selected_mc(mc_id)
	_populate_character_card()
	_setup_preview_frames()
	mc_select_overlay.visible = false
	main_margin.visible = true
	change_mc_button.visible = true
	play_button.grab_focus()


func _build_stage_grid() -> void:
	for child in stage_grid.get_children():
		child.queue_free()

	var first_btn: Button = null
	for num in range(1, GameManager.TOTAL_STAGES + 1):
		var stg := GameManager.get_stage_data(num)
		if stg == null:
			continue
		var card := _create_stage_card(stg)
		stage_grid.add_child(card)
		if num == GameManager.current_stage_number or first_btn == null:
			first_btn = card

	if first_btn != null:
		first_btn.grab_focus()


func _create_stage_card(stg: StageData) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(335, 98)

	var is_selected := stg.stage_number == GameManager.current_stage_number
	var accent := stg.accent_color
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.13, 0.09, 0.22, 0.96) if is_selected else Color(0.08, 0.06, 0.14, 0.94)
	normal.border_color = accent if is_selected else Color(accent.r, accent.g, accent.b, 0.6)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(8)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.17, 0.12, 0.28, 0.98)
	hover.border_color = accent

	var focus := hover.duplicate() as StyleBoxFlat
	focus.border_color = Color(1.0, 0.86, 0.42, 1.0)

	btn.add_theme_stylebox_override(&"normal", normal)
	btn.add_theme_stylebox_override(&"hover", hover)
	btn.add_theme_stylebox_override(&"pressed", hover)
	btn.add_theme_stylebox_override(&"focus", focus)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override(&"margin_left", 12)
	margin.add_theme_constant_override(&"margin_right", 12)
	margin.add_theme_constant_override(&"margin_top", 8)
	margin.add_theme_constant_override(&"margin_bottom", 8)
	btn.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override(&"separation", 3)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "LEVEL %d · %s" % [stg.stage_number, stg.stage_name]
	title.add_theme_font_size_override(&"font_size", 15)
	title.add_theme_color_override(&"font_color", accent)
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = stg.subtitle
	sub.add_theme_font_size_override(&"font_size", 12)
	sub.add_theme_color_override(&"font_color", Color(0.86, 0.84, 0.94, 0.92))
	vbox.add_child(sub)

	var enemy_names := _format_stage_enemies(stg)
	var meta := Label.new()
	meta.text = "♪ %s  |  %s" % [stg.bgm_title, enemy_names]
	meta.add_theme_font_size_override(&"font_size", 11)
	meta.add_theme_color_override(&"font_color", Color(0.7, 0.68, 0.82, 0.88))
	meta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	vbox.add_child(meta)

	btn.pressed.connect(_on_stage_chosen.bind(stg.stage_number))
	return btn


func _format_stage_enemies(stg: StageData) -> String:
	var names: Array[String] = []
	for path in stg.enemy_paths:
		var e := load(path) as EnemyData
		if e != null:
			names.append(e.display_name)
	var elite := load(stg.elite_enemy_path) as EnemyData
	if elite != null:
		names.append("Boss: %s" % elite.display_name)
	return ", ".join(names)


func _style_button(btn: Button, accent: Color, base_bg: Color) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = base_bg
	normal.border_color = Color(accent.r, accent.g, accent.b, 0.72)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(6)
	normal.content_margin_left = 18
	normal.content_margin_right = 18
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = base_bg.lightened(0.14)
	hover.border_color = accent

	var focus := hover.duplicate() as StyleBoxFlat
	focus.border_color = Color(1.0, 0.85, 0.45, 1.0)

	btn.add_theme_stylebox_override(&"normal", normal)
	btn.add_theme_stylebox_override(&"hover", hover)
	btn.add_theme_stylebox_override(&"pressed", hover)
	btn.add_theme_stylebox_override(&"focus", focus)
	btn.add_theme_color_override(&"font_color", Color(0.96, 0.94, 1.0, 1.0))
	btn.add_theme_color_override(&"font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	btn.add_theme_color_override(&"font_focus_color", Color(1.0, 0.95, 0.82, 1.0))


func _on_play_pressed() -> void:
	GameManager.go_to_lobby()


func _on_stage_select_pressed() -> void:
	stage_overlay.visible = true
	_build_stage_grid()


func _on_stage_chosen(stage_num: int) -> void:
	stage_overlay.visible = false
	GameManager.start_stage(stage_num)


func _on_close_stage_pressed() -> void:
	stage_overlay.visible = false
	stage_select_button.grab_focus()


func _on_controls_pressed() -> void:
	controls_overlay.visible = true
	close_button.grab_focus()


func _on_close_controls_pressed() -> void:
	controls_overlay.visible = false
	controls_button.grab_focus()


func _on_mute_pressed() -> void:
	AudioManager.toggle_mute()
	_sync_mute_label()


func _on_quit_pressed() -> void:
	get_tree().quit()
