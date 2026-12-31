extends Control

signal closed()

const NocturneUI := preload("res://ui/nocturne_ui.gd")
const NocturneLoc := preload("res://ui/nocturne_loc.gd")

const WEAPON_DISPLAY_NAMES := {
	&"ofuda_barrage": "Ofuda Barrage",
	&"royal_sword": "Nocturne Greatsword",
	&"eclipse_slash": "Eclipse Slash",
	&"spirit_lanterns": "Spirit Lanterns",
	&"astral_grimoire": "Astral Grimoire",
	&"katana_iaido": "Moonshadow Iaido",
}

var _card_panel: PanelContainer
var _title_label: Label
var _portrait: TextureRect
var _rank_label: Label
var _level_label: Label
var _role_label: Label
var _xp_bar: ProgressBar
var _xp_label: Label
var _key_cardholder: Label
var _key_dungeon: Label
var _key_treasury: Label
var _key_weapon: Label
var _key_enhance: Label
var _val_cardholder: Label
var _val_dungeon: Label
var _val_treasury: Label
var _val_weapon: Label
var _val_enhance: Label
var _close_button: Button
var _wax_seal: Control


func _ready() -> void:
	theme = NocturneUI.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()
	PlayerProgress.progress_changed.connect(refresh)
	EventBus.language_changed.connect(_on_language_changed)
	visibility_changed.connect(_on_visibility_changed)
	_refresh_portrait()


func _on_language_changed(_locale: String) -> void:
	refresh()


func _build_ui() -> void:
	for ch in get_children():
		ch.queue_free()

	var scrim := ColorRect.new()
	scrim.color = NocturneUI.SCRIM
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(scrim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	# Zero content margins on PanelContainer so corner brackets align flush with outer border
	_card_panel = PanelContainer.new()
	_card_panel.custom_minimum_size = Vector2(520, 0)
	_card_panel.add_theme_stylebox_override(&"panel", NocturneUI.make_vellum_style(NocturneUI.BG_VELLUM, NocturneUI.BRASS_BORDER, 0, 0))
	center.add_child(_card_panel)
	NocturneUI.attach_corner_brackets(_card_panel, NocturneUI.BRASS, 16.0, 8.0, 1.4, true)
	_card_panel.resized.connect(_sync_wax_seal_position)
	_card_panel.item_rect_changed.connect(_sync_wax_seal_position)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override(&"margin_left", 34)
	margin.add_theme_constant_override(&"margin_top", 28)
	margin.add_theme_constant_override(&"margin_right", 34)
	margin.add_theme_constant_override(&"margin_bottom", 28)
	_card_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 13)
	margin.add_child(vbox)

	# Header
	var header_box := VBoxContainer.new()
	header_box.add_theme_constant_override(&"separation", 6)
	header_box.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(header_box)

	var rule_wrap := CenterContainer.new()
	rule_wrap.add_child(NocturneUI.make_ornate_header_rule(360.0, NocturneUI.BRASS))
	header_box.add_child(rule_wrap)

	_title_label = Label.new()
	_title_label.text = NocturneLoc.t("gc_header")
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	NocturneUI.apply_font(_title_label, NocturneUI.font_display(), 15, NocturneUI.BRASS_BRIGHT)
	header_box.add_child(_title_label)

	vbox.add_child(NocturneUI.make_hairline())

	# Portrait Row
	var portrait_row := HBoxContainer.new()
	portrait_row.add_theme_constant_override(&"separation", 18)
	vbox.add_child(portrait_row)

	var portrait_frame := PanelContainer.new()
	portrait_frame.custom_minimum_size = Vector2(90, 90)
	portrait_frame.add_theme_stylebox_override(&"panel", NocturneUI.make_flat_style(Color(0.055, 0.045, 0.075, 0.96), NocturneUI.BRASS, 1, 0, 5, 5))
	portrait_row.add_child(portrait_frame)

	_portrait = TextureRect.new()
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.custom_minimum_size = Vector2(78, 78)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_frame.add_child(_portrait)

	var info_col := VBoxContainer.new()
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info_col.add_theme_constant_override(&"separation", 5)
	portrait_row.add_child(info_col)

	_rank_label = Label.new()
	_rank_label.text = "F-Rank · Iron Initiate"
	NocturneUI.apply_font(_rank_label, NocturneUI.font_display(), 21, NocturneUI.BONE)
	info_col.add_child(_rank_label)

	_level_label = Label.new()
	_level_label.text = "GUILD LICENSE LEVEL 1 / 10"
	NocturneUI.apply_font(_level_label, NocturneUI.font_mono(), 11, NocturneUI.BRASS_MUTED)
	info_col.add_child(_level_label)

	_role_label = Label.new()
	_role_label.text = "Shrine Exorcist · Royal Seal Division"
	NocturneUI.apply_font(_role_label, NocturneUI.font_body(), 12, NocturneUI.BONE_DIM)
	info_col.add_child(_role_label)

	# XP Progress Bar (slim 6px brass bar)
	var xp_box := VBoxContainer.new()
	xp_box.add_theme_constant_override(&"separation", 5)
	vbox.add_child(xp_box)

	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(0, 6)
	_xp_bar.show_percentage = false
	_xp_bar.add_theme_stylebox_override(&"background", NocturneUI.make_flat_style(Color(0.05, 0.045, 0.075, 0.96), NocturneUI.BRASS_HAIRLINE, 1, 0, 0, 0))
	_xp_bar.add_theme_stylebox_override(&"fill", NocturneUI.make_flat_style(NocturneUI.BRASS, Color.TRANSPARENT, 0, 0, 0, 0))
	xp_box.add_child(_xp_bar)

	_xp_label = Label.new()
	_xp_label.text = "Guild XP: 0 / 100"
	_xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	NocturneUI.apply_font(_xp_label, NocturneUI.font_mono(), 11, NocturneUI.BONE_MUTED)
	xp_box.add_child(_xp_label)

	vbox.add_child(NocturneUI.make_hairline())

	# Ledger Rows
	var ledger := VBoxContainer.new()
	ledger.add_theme_constant_override(&"separation", 0)
	vbox.add_child(ledger)

	var r_ch := _add_ledger_row(ledger, NocturneLoc.t("gc_cardholder"), NocturneUI.font_body_semibold(), NocturneUI.BONE, true)
	_key_cardholder = r_ch["key"] as Label
	_val_cardholder = r_ch["val"] as Label
	var r_dg := _add_ledger_row(ledger, NocturneLoc.t("gc_access"), NocturneUI.font_mono(), NocturneUI.BONE, true)
	_key_dungeon = r_dg["key"] as Label
	_val_dungeon = r_dg["val"] as Label
	var r_tr := _add_ledger_row(ledger, NocturneLoc.t("gc_treasury"), NocturneUI.font_mono(), NocturneUI.BRASS_BRIGHT, true)
	_key_treasury = r_tr["key"] as Label
	_val_treasury = r_tr["val"] as Label
	var r_wp := _add_ledger_row(ledger, NocturneLoc.t("gc_equipped"), NocturneUI.font_body_semibold(), NocturneUI.BONE, true)
	_key_weapon = r_wp["key"] as Label
	_val_weapon = r_wp["val"] as Label
	var r_en := _add_ledger_row(ledger, NocturneLoc.t("gc_enhance"), NocturneUI.font_mono(), NocturneUI.BONE_MUTED, false)
	_key_enhance = r_en["key"] as Label
	_val_enhance = r_en["val"] as Label

	vbox.add_child(NocturneUI.make_hairline())

	# Close Button
	var footer := CenterContainer.new()
	vbox.add_child(footer)

	_close_button = Button.new()
	_close_button.text = NocturneLoc.t("close_c_esc")
	_close_button.custom_minimum_size = Vector2(210, 38)
	NocturneUI.style_quiet_button(_close_button, 22, 8, 12)
	_close_button.pressed.connect(_close)
	footer.add_child(_close_button)

	# Stamped crimson wax seal overlay overlapping the decree's bottom-right corner
	var seal_layer := Control.new()
	seal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	seal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal_layer.z_index = 4
	add_child(seal_layer)

	_wax_seal = NocturneUI.make_seal_emblem(66.0, &"wax")
	_wax_seal.size = Vector2(66.0, 66.0)
	seal_layer.add_child(_wax_seal)


func _add_ledger_row(parent: VBoxContainer, key_text: String, value_font: Font, value_color: Color, add_rule: bool) -> Dictionary:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 34)
	row.add_theme_constant_override(&"separation", 12)

	var k_lbl := Label.new()
	k_lbl.text = key_text
	k_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	NocturneUI.apply_font(k_lbl, NocturneUI.font_body(), 13, NocturneUI.BONE_MUTED)
	row.add_child(k_lbl)

	var v_lbl := Label.new()
	v_lbl.text = "—"
	v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	NocturneUI.apply_font(v_lbl, value_font, 12, value_color)
	row.add_child(v_lbl)

	parent.add_child(row)
	if add_rule:
		parent.add_child(NocturneUI.make_hairline())
	return {"key": k_lbl, "val": v_lbl}


func _sync_wax_seal_position() -> void:
	if _wax_seal == null or _card_panel == null or not is_inside_tree():
		return
	var panel_rect: Rect2 = _card_panel.get_global_rect()
	if panel_rect.size.x < 10.0 or panel_rect.size.y < 10.0:
		return
	_wax_seal.global_position = panel_rect.position + panel_rect.size - Vector2(46.0, 46.0)


func _on_visibility_changed() -> void:
	if visible:
		call_deferred(&"_sync_wax_seal_position")


func _refresh_portrait() -> void:
	if _portrait == null:
		return
	var sheet_path: String = PlayerProgress.get_selected_mc_sheet_path()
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
		_portrait.texture = atlas


func _weapon_display_name(weapon_id: StringName) -> String:
	if WEAPON_DISPLAY_NAMES.has(weapon_id):
		return str(WEAPON_DISPLAY_NAMES[weapon_id])
	return String(weapon_id).replace("_", " ").capitalize()


func open_card() -> void:
	refresh()
	visible = true
	call_deferred(&"_sync_wax_seal_position")
	if _close_button != null:
		_close_button.grab_focus()


func refresh() -> void:
	if _rank_label == null:
		return
	_refresh_portrait()

	var rank: Dictionary = PlayerProgress.get_guild_rank_info()
	var col: Color = rank.get("color", NocturneUI.BRASS_BRIGHT) as Color
	var lvl: int = PlayerProgress.guild_level
	var max_lvl: int = PlayerProgress.MAX_GUILD_LEVEL
	var is_id: bool = NocturneLoc.is_indonesian()

	_title_label.text = NocturneLoc.t("gc_header")
	_role_label.text = "Shrine Exorcist · Divisi Segel Kerajaan" if is_id else "Shrine Exorcist · Royal Seal Division"
	_key_cardholder.text = NocturneLoc.t("gc_cardholder")
	_key_dungeon.text = NocturneLoc.t("gc_access")
	_key_treasury.text = NocturneLoc.t("gc_treasury")
	_key_weapon.text = NocturneLoc.t("gc_equipped")
	_key_enhance.text = NocturneLoc.t("gc_enhance")
	_close_button.text = NocturneLoc.t("close_c_esc")

	_rank_label.text = "%s · %s" % [str(rank.get("code", "F-Rank")), str(rank.get("title", "Iron Initiate"))]
	_rank_label.add_theme_color_override(&"font_color", col.lightened(0.14))
	_level_label.text = NocturneLoc.tf("gc_level", [lvl, max_lvl])

	if lvl >= max_lvl:
		_xp_bar.max_value = 1
		_xp_bar.value = 1
		_xp_label.text = NocturneLoc.t("gc_max_rank")
	else:
		var req: int = PlayerProgress.get_guild_xp_required(lvl)
		_xp_bar.max_value = req
		_xp_bar.value = PlayerProgress.guild_xp
		_xp_label.text = "Guild XP: %d / %d" % [PlayerProgress.guild_xp, req]

	_val_cardholder.text = "%s (Shrine Exorcist)" % PlayerProgress.get_selected_mc_name()
	_val_dungeon.text = NocturneLoc.tf("gc_access_val", [PlayerProgress.max_unlocked_stage()])
	_val_treasury.text = NocturneLoc.tf("gold_suffix", [PlayerProgress.gold])
	_val_weapon.text = _weapon_display_name(PlayerProgress.equipped_weapon_id)
	var enh_fmt := "Senjata +%d  ·  Armor +%d  ·  Sepatu +%d" if is_id else "Weapon +%d  ·  Armor +%d  ·  Boots +%d"
	_val_enhance.text = enh_fmt % [
		PlayerProgress.enhance_weapon,
		PlayerProgress.enhance_armor,
		PlayerProgress.enhance_boots,
	]
	call_deferred(&"_sync_wax_seal_position")


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"guild_card"):
		_close()
		get_viewport().set_input_as_handled()


func _close() -> void:
	visible = false
	closed.emit()
