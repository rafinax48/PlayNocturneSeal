extends Control

const NocturneUI := preload("res://ui/nocturne_ui.gd")
const NocturneLoc := preload("res://ui/nocturne_loc.gd")
const CHARACTER_PATH := "res://data/characters/exorcist.tres"
const WEAPON_PATH := "res://data/weapons/ofuda_barrage.tres"
const MENU_BGM_PATH := "res://assets/audio/bgm/menu.wav"

@onready var main_margin: MarginContainer = $MainMargin
@onready var eyebrow_label: Label = $MainMargin/RootVBox/TopBar/EyebrowLabel
@onready var change_mc_button: Button = $MainMargin/RootVBox/TopBar/ChangeMcButton

@onready var title_label: Label = $MainMargin/RootVBox/ContentRow/LeftColumn/TitleLabel
@onready var title_rule_slot: Control = $MainMargin/RootVBox/ContentRow/LeftColumn/TitleRuleSlot
@onready var tagline_label: Label = $MainMargin/RootVBox/ContentRow/LeftColumn/TaglineLabel
@onready var selected_stage_label: Label = $MainMargin/RootVBox/ContentRow/LeftColumn/SelectedStageLabel
@onready var play_button: Button = $MainMargin/RootVBox/ContentRow/LeftColumn/ButtonStack/PlayButton
@onready var stage_select_button: Button = $MainMargin/RootVBox/ContentRow/LeftColumn/ButtonStack/StageSelectButton
@onready var settings_button: Button = $MainMargin/RootVBox/ContentRow/LeftColumn/ButtonStack/SettingsButton
@onready var quit_button: Button = $MainMargin/RootVBox/ContentRow/LeftColumn/ButtonStack/QuitButton

@onready var footer_hint: Label = $MainMargin/RootVBox/BottomBar/FooterHint
@onready var version_label: Label = $MainMargin/RootVBox/BottomBar/VersionLabel

@onready var character_shrine: PanelContainer = $MainMargin/RootVBox/ContentRow/RightColumn/CharacterShrine
@onready var shrine_badge: Label = $MainMargin/RootVBox/ContentRow/RightColumn/CharacterShrine/CardMargin/CardVBox/CardBadge
@onready var sprite_stage: Control = $MainMargin/RootVBox/ContentRow/RightColumn/CharacterShrine/CardMargin/CardVBox/SpriteStage
@onready var preview_sprite: TextureRect = $MainMargin/RootVBox/ContentRow/RightColumn/CharacterShrine/CardMargin/CardVBox/SpriteStage/PreviewSprite
@onready var char_name_label: Label = $MainMargin/RootVBox/ContentRow/RightColumn/CharacterShrine/CardMargin/CardVBox/CharNameLabel
@onready var char_title_label: Label = $MainMargin/RootVBox/ContentRow/RightColumn/CharacterShrine/CardMargin/CardVBox/CharTitleLabel
@onready var shrine_rule_slot: Control = $MainMargin/RootVBox/ContentRow/RightColumn/CharacterShrine/CardMargin/CardVBox/HairlineSlot
@onready var weapon_label: Label = $MainMargin/RootVBox/ContentRow/RightColumn/CharacterShrine/CardMargin/CardVBox/WeaponLabel
@onready var stats_label: Label = $MainMargin/RootVBox/ContentRow/RightColumn/CharacterShrine/CardMargin/CardVBox/StatsLabel

@onready var stage_overlay: Control = $StageSelectOverlay
@onready var stage_panel: PanelContainer = $StageSelectOverlay/Center/StagePanel
@onready var stage_rule_slot: CenterContainer = $StageSelectOverlay/Center/StagePanel/StageMargin/StageVBox/StageRuleSlot
@onready var stage_header: Label = $StageSelectOverlay/Center/StagePanel/StageMargin/StageVBox/StageHeader
@onready var stage_subtitle: Label = $StageSelectOverlay/Center/StagePanel/StageMargin/StageVBox/StageSubtitle
@onready var stage_top_line: Control = $StageSelectOverlay/Center/StagePanel/StageMargin/StageVBox/StageTopLine
@onready var stage_grid: GridContainer = $StageSelectOverlay/Center/StagePanel/StageMargin/StageVBox/StageGrid
@onready var stage_bottom_line: Control = $StageSelectOverlay/Center/StagePanel/StageMargin/StageVBox/StageBottomLine
@onready var stage_back_button: Button = $StageSelectOverlay/Center/StagePanel/StageMargin/StageVBox/StageFooter/StageBackButton
@onready var stage_unlock_label: Label = $StageSelectOverlay/Center/StagePanel/StageMargin/StageVBox/StageFooter/StageUnlockLabel
@onready var stage_enter_button: Button = $StageSelectOverlay/Center/StagePanel/StageMargin/StageVBox/StageFooter/StageEnterButton

@onready var mc_select_overlay: Control = $McSelectOverlay
@onready var select_eyebrow: Label = $McSelectOverlay/Center/SelectVBox/SelectEyebrow
@onready var select_header: Label = $McSelectOverlay/Center/SelectVBox/SelectHeader
@onready var select_rule_slot: CenterContainer = $McSelectOverlay/Center/SelectVBox/SelectRuleSlot
@onready var select_sub: Label = $McSelectOverlay/Center/SelectVBox/SelectSub
@onready var female_shrine: PanelContainer = $McSelectOverlay/Center/SelectVBox/CardsRow/FemaleShrine
@onready var female_eyebrow: Label = $McSelectOverlay/Center/SelectVBox/CardsRow/FemaleShrine/Margin/VBox/FemaleEyebrow
@onready var female_sprite: TextureRect = $McSelectOverlay/Center/SelectVBox/CardsRow/FemaleShrine/Margin/VBox/SpriteBox/FemaleSprite
@onready var female_name: Label = $McSelectOverlay/Center/SelectVBox/CardsRow/FemaleShrine/Margin/VBox/FemaleName
@onready var female_rule_slot: Control = $McSelectOverlay/Center/SelectVBox/CardsRow/FemaleShrine/Margin/VBox/HairlineSlot
@onready var female_stats: Label = $McSelectOverlay/Center/SelectVBox/CardsRow/FemaleShrine/Margin/VBox/FemaleStats
@onready var select_female_button: Button = $McSelectOverlay/Center/SelectVBox/CardsRow/FemaleShrine/Margin/VBox/SelectFemaleButton
@onready var male_shrine: PanelContainer = $McSelectOverlay/Center/SelectVBox/CardsRow/MaleShrine
@onready var male_eyebrow: Label = $McSelectOverlay/Center/SelectVBox/CardsRow/MaleShrine/Margin/VBox/MaleEyebrow
@onready var male_sprite: TextureRect = $McSelectOverlay/Center/SelectVBox/CardsRow/MaleShrine/Margin/VBox/SpriteBox/MaleSprite
@onready var male_name: Label = $McSelectOverlay/Center/SelectVBox/CardsRow/MaleShrine/Margin/VBox/MaleName
@onready var male_rule_slot: Control = $McSelectOverlay/Center/SelectVBox/CardsRow/MaleShrine/Margin/VBox/HairlineSlot
@onready var male_stats: Label = $McSelectOverlay/Center/SelectVBox/CardsRow/MaleShrine/Margin/VBox/MaleStats
@onready var select_male_button: Button = $McSelectOverlay/Center/SelectVBox/CardsRow/MaleShrine/Margin/VBox/SelectMaleButton
@onready var select_back_button: Button = $McSelectOverlay/Center/SelectVBox/SelectBackWrap/SelectBackButton

@onready var settings_modal: Control = $SettingsModal

var _idle_frames: Array[AtlasTexture] = []
var _female_idle_frames: Array[AtlasTexture] = []
var _male_idle_frames: Array[AtlasTexture] = []
var _anim_timer: float = 0.0
var _frame_idx: int = 0
var _selected_quick_stage: int = 1


func _ready() -> void:
	theme = NocturneUI.get_theme()
	GameManager.set_state(GameManager.GameState.MENU)
	AudioManager.play_music(MENU_BGM_PATH, 0.6)
	stage_overlay.visible = false
	settings_modal.visible = false

	_apply_nocturne_styling()
	_populate_character_card()
	_setup_mc_select_previews()
	_setup_preview_frames()
	_sync_selected_stage()

	play_button.pressed.connect(_on_play_pressed)
	stage_select_button.pressed.connect(_on_stage_select_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	stage_back_button.pressed.connect(_on_close_stage_pressed)
	stage_enter_button.pressed.connect(_on_enter_selected_stage_pressed)
	change_mc_button.pressed.connect(_on_change_mc_pressed)
	select_female_button.pressed.connect(_on_mc_selected.bind(PlayerProgress.MC_FEMALE))
	select_male_button.pressed.connect(_on_mc_selected.bind(PlayerProgress.MC_MALE))
	select_back_button.pressed.connect(_on_close_mc_select_pressed)
	settings_modal.closed.connect(_on_settings_closed)
	EventBus.language_changed.connect(_on_language_changed)

	if PlayerProgress.has_selected_mc():
		mc_select_overlay.visible = false
		main_margin.visible = true
		change_mc_button.visible = true
		play_button.grab_focus()
		_refresh_menu_diamonds()
	else:
		main_margin.visible = false
		change_mc_button.visible = false
		select_back_button.visible = false
		mc_select_overlay.visible = true
		select_female_button.grab_focus()

	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _apply_nocturne_styling() -> void:
	var disp := NocturneUI.font_display()
	var body := NocturneUI.font_body()
	var body_semi := NocturneUI.font_body_semibold()
	var mono := NocturneUI.font_mono()

	# Top bar
	NocturneUI.apply_font(eyebrow_label, disp, 11, NocturneUI.BONE_MUTED)
	NocturneUI.style_quiet_button(change_mc_button, 16, 7, 11)

	# Left column title & metadata
	NocturneUI.apply_font(title_label, disp, 52, NocturneUI.BONE)
	title_label.add_theme_color_override(&"font_shadow_color", Color(0.02, 0.015, 0.04, 0.85))
	title_label.add_theme_constant_override(&"shadow_offset_x", 0)
	title_label.add_theme_constant_override(&"shadow_offset_y", 3)
	title_label.add_theme_constant_override(&"shadow_outline_size", 6)

	_replace_with_child(title_rule_slot, NocturneUI.make_ornate_header_rule(420.0, NocturneUI.BRASS))
	NocturneUI.apply_font(tagline_label, body, 15, NocturneUI.BONE_MUTED)
	NocturneUI.apply_font(selected_stage_label, mono, 12, NocturneUI.BRASS)

	# Frameless typographic diamond menu list
	NocturneUI.style_frameless_menu_button(play_button, 15, true)
	NocturneUI.style_frameless_menu_button(stage_select_button, 15, true)
	NocturneUI.style_frameless_menu_button(settings_button, 15, true)
	NocturneUI.style_frameless_menu_button(quit_button, 14, false)

	# Bottom bar
	NocturneUI.apply_font(footer_hint, body, 11, NocturneUI.BONE_DIM)
	NocturneUI.apply_font(version_label, mono, 11, NocturneUI.BONE_DIM)
	version_label.text = "NOCTURNE SEAL  ·  v1.0"

	# Right open corner-bracketed character shrine (no heavy rounded box)
	var shrine_bg := StyleBoxFlat.new()
	shrine_bg.bg_color = Color(0.05, 0.042, 0.075, 0.22)
	shrine_bg.set_border_width_all(0)
	shrine_bg.set_corner_radius_all(0)
	character_shrine.add_theme_stylebox_override(&"panel", shrine_bg)
	NocturneUI.attach_corner_brackets(character_shrine, NocturneUI.BRASS, 18.0, 0.0, 1.4, true)

	NocturneUI.apply_font(shrine_badge, disp, 10, NocturneUI.BRASS_MUTED)
	preview_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_add_ground_shadow(sprite_stage, Vector2(88, 18), 0.28)
	NocturneUI.apply_font(char_name_label, disp, 28, NocturneUI.BONE)
	NocturneUI.apply_font(char_title_label, disp, 11, NocturneUI.BRASS_MUTED)
	_replace_with_child(shrine_rule_slot, NocturneUI.make_hairline(NocturneUI.BRASS_HAIRLINE))
	NocturneUI.apply_font(weapon_label, body_semi, 14, NocturneUI.BRASS_BRIGHT)
	NocturneUI.apply_font(stats_label, mono, 11, NocturneUI.BONE_MUTED)

	# Quick Dungeon Stage Select Overlay (dark vellum + brass corner filigrees)
	stage_panel.add_theme_stylebox_override(&"panel", NocturneUI.make_vellum_style(NocturneUI.BG_VELLUM, NocturneUI.BRASS_HAIRLINE, 36, 26))
	NocturneUI.attach_corner_brackets(stage_panel, NocturneUI.BRASS, 16.0, 8.0, 1.4, true)
	_replace_with_child(stage_rule_slot, NocturneUI.make_ornate_header_rule(420.0, NocturneUI.BRASS))
	NocturneUI.apply_font(stage_header, disp, 26, NocturneUI.BRASS_BRIGHT)
	NocturneUI.apply_font(stage_subtitle, body, 13, NocturneUI.BONE_MUTED)
	_replace_with_child(stage_top_line, NocturneUI.make_hairline(NocturneUI.BRASS_HAIRLINE))
	_replace_with_child(stage_bottom_line, NocturneUI.make_hairline(NocturneUI.BRASS_HAIRLINE))
	NocturneUI.apply_font(stage_unlock_label, mono, 11, NocturneUI.BONE_DIM)
	NocturneUI.style_quiet_button(stage_back_button, 20, 9, 12)
	NocturneUI.style_primary_brass_button(stage_enter_button, 22, 9, 12)

	# Character Select Overlay (two open corner-bracketed shrines)
	NocturneUI.apply_font(select_eyebrow, disp, 11, NocturneUI.BRASS_MUTED)
	NocturneUI.apply_font(select_header, disp, 32, NocturneUI.BONE)
	_replace_with_child(select_rule_slot, NocturneUI.make_ornate_header_rule(420.0, NocturneUI.BRASS))
	NocturneUI.apply_font(select_sub, body, 13, NocturneUI.BONE_MUTED)

	for shrine: PanelContainer in [female_shrine, male_shrine]:
		var sbg := StyleBoxFlat.new()
		sbg.bg_color = Color(0.055, 0.048, 0.082, 0.34)
		sbg.set_border_width_all(0)
		shrine.add_theme_stylebox_override(&"panel", sbg)
		NocturneUI.attach_corner_brackets(shrine, NocturneUI.BRASS, 18.0, 0.0, 1.4, true)

	NocturneUI.apply_font(female_eyebrow, disp, 10, NocturneUI.BRASS_MUTED)
	NocturneUI.apply_font(male_eyebrow, disp, 10, NocturneUI.BRASS_MUTED)
	female_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	male_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_add_ground_shadow(female_sprite.get_parent() as Control, Vector2(92, 18), 0.28)
	_add_ground_shadow(male_sprite.get_parent() as Control, Vector2(92, 18), 0.28)
	NocturneUI.apply_font(female_name, disp, 24, NocturneUI.BONE)
	NocturneUI.apply_font(male_name, disp, 24, NocturneUI.BONE)
	_replace_with_child(female_rule_slot, NocturneUI.make_hairline(NocturneUI.BRASS_HAIRLINE))
	_replace_with_child(male_rule_slot, NocturneUI.make_hairline(NocturneUI.BRASS_HAIRLINE))
	NocturneUI.apply_font(female_stats, mono, 11, NocturneUI.BONE_MUTED)
	NocturneUI.apply_font(male_stats, mono, 11, NocturneUI.BONE_MUTED)
	NocturneUI.style_primary_brass_button(select_female_button, 20, 10, 12)
	NocturneUI.style_primary_brass_button(select_male_button, 20, 10, 12)
	NocturneUI.style_frameless_menu_button(select_back_button, 12, false)
	_apply_localized_text()


func _apply_localized_text() -> void:
	eyebrow_label.text = NocturneLoc.t("mm_eyebrow")
	change_mc_button.text = NocturneLoc.t("mm_switch_char")
	tagline_label.text = NocturneLoc.t("mm_tagline")
	footer_hint.text = NocturneLoc.t("mm_nav_hint")
	shrine_badge.text = NocturneLoc.t("mm_active_exorcist")

	stage_header.text = NocturneLoc.t("mm_quick_title")
	stage_subtitle.text = NocturneLoc.t("mm_quick_sub")
	stage_back_button.text = NocturneLoc.t("back_esc")
	stage_enter_button.text = NocturneLoc.tf("mm_enter_level", [_selected_quick_stage])

	select_header.text = NocturneLoc.t("mm_choose_exorcist")
	select_sub.text = NocturneLoc.t("mm_choose_sub")
	select_female_button.text = NocturneLoc.t("mm_select_grace")
	select_male_button.text = NocturneLoc.t("mm_select_gavin")

	play_button.set_meta(&"raw_label", NocturneLoc.t("mm_enter_kingdom"))
	stage_select_button.set_meta(&"raw_label", NocturneLoc.t("mm_quick_dungeon"))
	settings_button.set_meta(&"raw_label", NocturneLoc.t("mm_settings"))
	quit_button.set_meta(&"raw_label", NocturneLoc.t("mm_quit"))
	select_back_button.set_meta(&"raw_label", NocturneLoc.t("back_esc"))

	_sync_selected_stage()
	_refresh_menu_diamonds()


func _on_language_changed(_locale: String) -> void:
	_apply_localized_text()
	if stage_overlay.visible:
		_build_stage_grid(false)


func _replace_with_child(container: Control, child: Control) -> void:
	for existing in container.get_children():
		existing.queue_free()
	if container is BoxContainer or container is CenterContainer:
		container.add_child(child)
	else:
		child.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		container.add_child(child)


func _add_ground_shadow(stage: Control, shadow_size: Vector2, alpha: float) -> void:
	if stage == null:
		return
	var sh := _SpriteShadow.new()
	sh.shadow_size = shadow_size
	sh.shadow_alpha = alpha
	sh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(sh)
	stage.move_child(sh, 0)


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
	if settings_modal != null and settings_modal.visible:
		return
	if event.is_action_pressed(&"pause"):
		if mc_select_overlay.visible and PlayerProgress.has_selected_mc():
			_on_close_mc_select_pressed()
			get_viewport().set_input_as_handled()
		elif stage_overlay.visible:
			_on_close_stage_pressed()
			get_viewport().set_input_as_handled()


func _sync_selected_stage() -> void:
	var rank := PlayerProgress.get_guild_rank_info()
	selected_stage_label.text = NocturneLoc.tf("mm_status", [
		str(rank["code"]),
		PlayerProgress.guild_level,
		PlayerProgress.gold,
		PlayerProgress.max_unlocked_stage(),
	])


func _populate_character_card() -> void:
	var char_data := load(CHARACTER_PATH) as CharacterData
	var equipped_path := PlayerProgress.get_equipped_weapon_path()
	var wpn_data := load(equipped_path) as WeaponData
	if wpn_data == null:
		wpn_data = load(WEAPON_PATH) as WeaponData

	if char_data != null:
		char_name_label.text = PlayerProgress.get_selected_mc_name().to_upper()
		char_title_label.text = char_data.title.to_upper()
		var stat_text := "HP %d  ·  SPD %d  ·  CRIT %d%%" % [
			roundi(char_data.max_hp),
			roundi(char_data.move_speed),
			roundi(char_data.crit_chance * 100.0),
		]
		stats_label.text = stat_text
		female_stats.text = stat_text
		male_stats.text = stat_text
	if wpn_data != null:
		weapon_label.text = wpn_data.display_name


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
	select_back_button.visible = PlayerProgress.has_selected_mc()
	mc_select_overlay.visible = true
	if PlayerProgress.selected_mc == PlayerProgress.MC_MALE:
		select_male_button.grab_focus()
	else:
		select_female_button.grab_focus()


func _refresh_menu_diamonds() -> void:
	for btn: Button in [play_button, stage_select_button, settings_button, quit_button, select_back_button]:
		var raw: String = str(btn.get_meta(&"raw_label", btn.text))
		var active: bool = btn.has_focus() or btn.is_hovered()
		btn.text = ("◆  " if active else "◇  ") + raw
		btn.add_theme_color_override(&"font_color", NocturneUI.BRASS_BRIGHT if active else NocturneUI.BONE_MUTED)


func _on_close_mc_select_pressed() -> void:
	if not PlayerProgress.has_selected_mc():
		return
	mc_select_overlay.visible = false
	main_margin.visible = true
	change_mc_button.visible = true
	play_button.grab_focus()
	_refresh_menu_diamonds()


func _on_mc_selected(mc_id: String) -> void:
	PlayerProgress.set_selected_mc(mc_id)
	_populate_character_card()
	_setup_preview_frames()
	mc_select_overlay.visible = false
	main_margin.visible = true
	change_mc_button.visible = true
	play_button.grab_focus()
	_refresh_menu_diamonds()


func _build_stage_grid(refocus: bool = true) -> void:
	for child in stage_grid.get_children():
		child.queue_free()

	var max_unlocked := PlayerProgress.max_unlocked_stage()
	if refocus:
		_selected_quick_stage = clampi(GameManager.current_stage_number, 1, max_unlocked)
	else:
		_selected_quick_stage = clampi(_selected_quick_stage, 1, max_unlocked)
	var rank := PlayerProgress.get_guild_rank_info()
	stage_unlock_label.text = NocturneLoc.tf("mm_status", [
		str(rank["code"]),
		PlayerProgress.guild_level,
		PlayerProgress.gold,
		max_unlocked,
	])
	stage_enter_button.text = NocturneLoc.tf("mm_enter_level", [_selected_quick_stage])

	var focus_btn: Button = null
	for num in range(1, GameManager.TOTAL_STAGES + 1):
		var stg := GameManager.get_stage_data(num)
		if stg == null:
			continue
		var unlocked := num <= max_unlocked
		var card := _create_stage_card(stg, unlocked)
		stage_grid.add_child(card)
		if unlocked and (num == _selected_quick_stage or focus_btn == null):
			focus_btn = card

	if refocus:
		if focus_btn != null:
			focus_btn.grab_focus()
		else:
			stage_back_button.grab_focus()


func _create_stage_card(stg: StageData, unlocked: bool) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(186, 154)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var is_current := unlocked and stg.stage_number == _selected_quick_stage
	var normal := StyleBoxFlat.new()
	var hover := StyleBoxFlat.new()
	var focus := StyleBoxFlat.new()
	if unlocked:
		normal.bg_color = Color(0.11, 0.092, 0.145, 0.96) if is_current else Color(0.085, 0.074, 0.115, 0.96)
		normal.border_color = NocturneUI.BRASS if is_current else NocturneUI.BRASS_BORDER
		normal.set_border_width_all(1)
		normal.set_corner_radius_all(0)

		hover = normal.duplicate() as StyleBoxFlat
		hover.bg_color = Color(0.155, 0.125, 0.195, 0.98)
		hover.border_color = NocturneUI.BRASS_BRIGHT

		focus = hover.duplicate() as StyleBoxFlat
		focus.bg_color = Color(0.175, 0.140, 0.215, 0.99)
		focus.border_color = Color("#F5DCA9")
	else:
		normal.bg_color = Color(0.055, 0.048, 0.072, 0.85)
		normal.border_color = Color(0.35, 0.30, 0.25, 0.24)
		normal.set_border_width_all(1)
		normal.set_corner_radius_all(0)
		hover = normal.duplicate() as StyleBoxFlat
		focus = normal.duplicate() as StyleBoxFlat
		btn.disabled = true
		btn.focus_mode = Control.FOCUS_NONE

	btn.add_theme_stylebox_override(&"normal", normal)
	btn.add_theme_stylebox_override(&"hover", hover)
	btn.add_theme_stylebox_override(&"pressed", focus)
	btn.add_theme_stylebox_override(&"focus", focus)
	btn.add_theme_stylebox_override(&"disabled", normal)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override(&"margin_left", 12)
	margin.add_theme_constant_override(&"margin_right", 12)
	margin.add_theme_constant_override(&"margin_top", 10)
	margin.add_theme_constant_override(&"margin_bottom", 10)
	btn.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override(&"separation", 5)
	margin.add_child(vbox)

	# Top row: Realm number + status badge
	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(top_row)

	var num_lbl := Label.new()
	num_lbl.text = "LV.%02d" % stg.stage_number
	num_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	NocturneUI.apply_font(num_lbl, NocturneUI.font_mono(), 11, NocturneUI.BRASS if unlocked else NocturneUI.BONE_DIM)
	top_row.add_child(num_lbl)

	if unlocked:
		var badge := Label.new()
		badge.text = NocturneLoc.t("shop_unlocked")
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		NocturneUI.apply_font(badge, NocturneUI.font_mono(), 9, NocturneUI.BRASS_BRIGHT if is_current else NocturneUI.BONE_MUTED)
		top_row.add_child(badge)
	else:
		var lock_wrap := HBoxContainer.new()
		lock_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock_wrap.add_theme_constant_override(&"separation", 4)
		var lock_icon := _LockGlyph.new()
		lock_icon.custom_minimum_size = Vector2(10, 12)
		lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock_wrap.add_child(lock_icon)
		var lock_lbl := Label.new()
		lock_lbl.text = NocturneLoc.t("shop_locked")
		lock_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		NocturneUI.apply_font(lock_lbl, NocturneUI.font_mono(), 9, NocturneUI.BONE_DIM)
		lock_wrap.add_child(lock_lbl)
		top_row.add_child(lock_wrap)

	vbox.add_child(NocturneUI.make_hairline(NocturneUI.BRASS_HAIRLINE if unlocked else Color(0.35, 0.30, 0.25, 0.16)))

	var title := Label.new()
	title.text = stg.stage_name
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	NocturneUI.apply_font(title, NocturneUI.font_display(), 12, NocturneUI.BONE if unlocked else NocturneUI.BONE_DIM)
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = stg.subtitle
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	NocturneUI.apply_font(sub, NocturneUI.font_body(), 10, NocturneUI.BONE_MUTED if unlocked else Color(0.45, 0.42, 0.38, 0.65))
	vbox.add_child(sub)

	var foot := Label.new()
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if unlocked:
		foot.text = "◆ " + NocturneLoc.t("shop_enter_realm")
		NocturneUI.apply_font(foot, NocturneUI.font_mono(), 9, NocturneUI.BRASS_BRIGHT)
		btn.pressed.connect(_on_stage_chosen.bind(stg.stage_number))
		btn.focus_entered.connect(func() -> void:
			_selected_quick_stage = stg.stage_number
			stage_enter_button.text = NocturneLoc.tf("mm_enter_level", [_selected_quick_stage])
		)
		btn.mouse_entered.connect(func() -> void:
			_selected_quick_stage = stg.stage_number
			stage_enter_button.text = NocturneLoc.tf("mm_enter_level", [_selected_quick_stage])
		)
	else:
		foot.text = NocturneLoc.tf("shop_req_lv", [stg.stage_number])
		NocturneUI.apply_font(foot, NocturneUI.font_mono(), 9, NocturneUI.BONE_DIM)
	vbox.add_child(foot)

	return btn


func _on_play_pressed() -> void:
	GameManager.go_to_lobby()


func _on_stage_select_pressed() -> void:
	stage_overlay.visible = true
	_build_stage_grid()


func _on_stage_chosen(stage_num: int) -> void:
	if stage_num > PlayerProgress.max_unlocked_stage():
		return
	stage_overlay.visible = false
	GameManager.start_stage(stage_num)


func _on_enter_selected_stage_pressed() -> void:
	_on_stage_chosen(_selected_quick_stage)


func _on_close_stage_pressed() -> void:
	stage_overlay.visible = false
	stage_select_button.grab_focus()
	_refresh_menu_diamonds()


func _on_settings_pressed() -> void:
	settings_modal.open_settings()


func _on_settings_closed() -> void:
	settings_button.grab_focus()
	_refresh_menu_diamonds()


func _on_quit_pressed() -> void:
	get_tree().quit()


class _SpriteShadow:
	extends Control
	var shadow_size: Vector2 = Vector2(88, 18)
	var shadow_alpha: float = 0.28

	func _draw() -> void:
		var cx := size.x * 0.5
		var cy := size.y * 0.84
		draw_set_transform(Vector2(cx, cy), 0.0, Vector2(1.0, shadow_size.y / maxf(1.0, shadow_size.x)))
		draw_circle(Vector2.ZERO, shadow_size.x * 0.5, Color(0.01, 0.008, 0.02, shadow_alpha))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


class _LockGlyph:
	extends Control

	func _draw() -> void:
		var col := Color("#746B5E")
		draw_arc(Vector2(5.0, 4.5), 3.0, PI, TAU, 12, col, 1.2)
		draw_rect(Rect2(1.5, 4.8, 7.0, 5.8), col, false, 1.2)
		draw_circle(Vector2(5.0, 7.7), 1.0, col)
