extends Control

signal closed()

const NocturneUI := preload("res://ui/nocturne_ui.gd")
const NocturneLoc := preload("res://ui/nocturne_loc.gd")

const KEYBIND_ROWS: Array[Dictionary] = [
	{"key": "kb_move", "keys": ["WASD", "Arrows"]},
	{"key": "kb_aim", "keys": ["Mouse", "LMB"]},
	{"key": "kb_dash", "keys": ["Space", "Shift"]},
	{"key": "kb_interact", "keys": ["E", "F"]},
	{"key": "kb_skills", "keys": ["1", "2", "3"]},
	{"key": "kb_pot_heal", "keys": ["Q"]},
	{"key": "kb_pot_fury", "keys": ["E"]},
	{"key": "kb_pot_ward", "keys": ["R"]},
	{"key": "kb_guild_card", "keys": ["C"]},
	{"key": "kb_pause", "keys": ["Esc"]},
]

var _master_slider: HSlider
var _master_pct: Label
var _music_slider: HSlider
var _music_pct: Label
var _sfx_slider: HSlider
var _sfx_pct: Label
var _mute_btn: Button
var _fullscreen_btn: Button
var _lang_btn: Button
var _reset_btn: Button
var _close_btn: Button
var _loc_wired: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = NocturneUI.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()
	AudioManager.mute_changed.connect(func(_m: bool) -> void: _sync_values())
	if not _loc_wired and EventBus.has_signal(&"language_changed"):
		_loc_wired = true
		EventBus.language_changed.connect(_on_language_changed)
	_sync_values()


func _on_language_changed(_locale: String) -> void:
	var had_focus := visible and _lang_btn != null and _lang_btn.has_focus()
	_build_ui()
	_sync_values()
	if had_focus and _lang_btn != null:
		_lang_btn.grab_focus()


func open_settings() -> void:
	_sync_values()
	visible = true
	if _close_btn != null:
		_close_btn.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"pause"):
		_close()
		get_viewport().set_input_as_handled()


func _close() -> void:
	visible = false
	closed.emit()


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

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(920, 560)
	panel.add_theme_stylebox_override(&"panel", NocturneUI.make_vellum_style(NocturneUI.BG_VELLUM, NocturneUI.BRASS_HAIRLINE, 0, 0))
	center.add_child(panel)
	NocturneUI.attach_corner_brackets(panel, NocturneUI.BRASS, 16.0, 8.0, 1.4, true)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override(&"margin_left", 44)
	margin.add_theme_constant_override(&"margin_right", 44)
	margin.add_theme_constant_override(&"margin_top", 30)
	margin.add_theme_constant_override(&"margin_bottom", 30)
	panel.add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override(&"separation", 18)
	margin.add_child(root_vbox)

	# Header
	var header_box := VBoxContainer.new()
	header_box.add_theme_constant_override(&"separation", 6)
	header_box.alignment = BoxContainer.ALIGNMENT_CENTER
	root_vbox.add_child(header_box)

	var rule_wrap := CenterContainer.new()
	rule_wrap.add_child(NocturneUI.make_ornate_header_rule(420.0, NocturneUI.BRASS))
	header_box.add_child(rule_wrap)

	var title := Label.new()
	title.text = NocturneLoc.t("settings_title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	NocturneUI.apply_font(title, NocturneUI.font_display(), 28, NocturneUI.BRASS_BRIGHT)
	header_box.add_child(title)

	root_vbox.add_child(NocturneUI.make_hairline())

	# Two-column content
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override(&"separation", 42)
	root_vbox.add_child(cols)

	# Left column: Audio + Display
	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.add_theme_constant_override(&"separation", 14)
	cols.add_child(left_col)

	var audio_hdr := Label.new()
	audio_hdr.text = NocturneLoc.t("settings_audio")
	NocturneUI.apply_font(audio_hdr, NocturneUI.font_display(), 14, NocturneUI.BRASS)
	left_col.add_child(audio_hdr)

	var m_row := _make_slider_row(NocturneLoc.t("settings_master"), &"Master")
	left_col.add_child(m_row["row"] as Control)
	_master_slider = m_row["slider"] as HSlider
	_master_pct = m_row["pct"] as Label

	var mu_row := _make_slider_row(NocturneLoc.t("settings_music"), &"Music")
	left_col.add_child(mu_row["row"] as Control)
	_music_slider = mu_row["slider"] as HSlider
	_music_pct = mu_row["pct"] as Label

	var sfx_row := _make_slider_row(NocturneLoc.t("settings_sfx"), &"SFX")
	left_col.add_child(sfx_row["row"] as Control)
	_sfx_slider = sfx_row["slider"] as HSlider
	_sfx_pct = sfx_row["pct"] as Label

	left_col.add_child(NocturneUI.make_hairline())

	var mute_row := HBoxContainer.new()
	var mute_lbl := Label.new()
	mute_lbl.text = NocturneLoc.t("settings_mute_all")
	mute_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	NocturneUI.apply_font(mute_lbl, NocturneUI.font_body(), 14, NocturneUI.BONE)
	mute_row.add_child(mute_lbl)
	_mute_btn = Button.new()
	_mute_btn.custom_minimum_size = Vector2(72, 32)
	NocturneUI.style_quiet_button(_mute_btn, 12, 4, 11)
	_mute_btn.pressed.connect(func() -> void:
		AudioManager.toggle_mute()
		_sync_values()
	)
	mute_row.add_child(_mute_btn)
	left_col.add_child(mute_row)

	var disp_spacer := Control.new()
	disp_spacer.custom_minimum_size = Vector2(0, 8)
	left_col.add_child(disp_spacer)

	var disp_hdr := Label.new()
	disp_hdr.text = NocturneLoc.t("settings_display")
	NocturneUI.apply_font(disp_hdr, NocturneUI.font_display(), 14, NocturneUI.BRASS)
	left_col.add_child(disp_hdr)

	var fs_row := HBoxContainer.new()
	var fs_lbl := Label.new()
	fs_lbl.text = NocturneLoc.t("settings_fullscreen")
	fs_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	NocturneUI.apply_font(fs_lbl, NocturneUI.font_body(), 14, NocturneUI.BONE)
	fs_row.add_child(fs_lbl)
	_fullscreen_btn = Button.new()
	_fullscreen_btn.custom_minimum_size = Vector2(72, 32)
	NocturneUI.style_quiet_button(_fullscreen_btn, 12, 4, 11)
	_fullscreen_btn.pressed.connect(_on_toggle_fullscreen)
	fs_row.add_child(_fullscreen_btn)
	left_col.add_child(fs_row)

	left_col.add_child(NocturneUI.make_hairline())

	var lang_row := HBoxContainer.new()
	var lang_lbl := Label.new()
	lang_lbl.text = NocturneLoc.t("settings_language")
	lang_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	NocturneUI.apply_font(lang_lbl, NocturneUI.font_body(), 14, NocturneUI.BONE)
	lang_row.add_child(lang_lbl)
	_lang_btn = Button.new()
	_lang_btn.custom_minimum_size = Vector2(158, 32)
	NocturneUI.style_quiet_button(_lang_btn, 12, 4, 11)
	_lang_btn.pressed.connect(func() -> void: NocturneLoc.toggle_locale())
	lang_row.add_child(_lang_btn)
	left_col.add_child(lang_row)

	# Vertical divider
	cols.add_child(NocturneUI.make_hairline(NocturneUI.BRASS_HAIRLINE, true))

	# Right column: Controls & Keybinds
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override(&"separation", 0)
	cols.add_child(right_col)

	var ctrl_hdr := Label.new()
	ctrl_hdr.text = NocturneLoc.t("settings_controls")
	NocturneUI.apply_font(ctrl_hdr, NocturneUI.font_display(), 14, NocturneUI.BRASS)
	right_col.add_child(ctrl_hdr)

	var pad_top := Control.new()
	pad_top.custom_minimum_size = Vector2(0, 8)
	right_col.add_child(pad_top)

	for i in KEYBIND_ROWS.size():
		var entry: Dictionary = KEYBIND_ROWS[i]
		var row := HBoxContainer.new()
		row.custom_minimum_size = Vector2(0, 32)
		var lbl := Label.new()
		lbl.text = NocturneLoc.t(str(entry["key"]))
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		NocturneUI.apply_font(lbl, NocturneUI.font_body(), 13, NocturneUI.BONE_MUTED)
		row.add_child(lbl)

		var keys: Array = entry["keys"] as Array
		var key_box := HBoxContainer.new()
		key_box.add_theme_constant_override(&"separation", 5)
		key_box.alignment = BoxContainer.ALIGNMENT_END
		for k_idx in keys.size():
			if k_idx > 0 and keys.size() == 2 and str(entry["key"]) != "kb_skills":
				var sep := Label.new()
				sep.text = "/"
				NocturneUI.apply_font(sep, NocturneUI.font_mono(), 11, NocturneUI.BONE_DIM)
				key_box.add_child(sep)
			key_box.add_child(NocturneUI.make_keycap(str(keys[k_idx]), 10, false))
		row.add_child(key_box)
		right_col.add_child(row)
		if i < KEYBIND_ROWS.size() - 1:
			right_col.add_child(NocturneUI.make_hairline())

	root_vbox.add_child(NocturneUI.make_hairline())

	# Footer
	var footer := HBoxContainer.new()
	root_vbox.add_child(footer)

	_reset_btn = Button.new()
	_reset_btn.text = NocturneLoc.t("settings_reset")
	NocturneUI.style_frameless_menu_button(_reset_btn, 12, false)
	_reset_btn.pressed.connect(_on_reset_defaults)
	footer.add_child(_reset_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)

	_close_btn = Button.new()
	_close_btn.text = NocturneLoc.t("close_esc")
	_close_btn.custom_minimum_size = Vector2(180, 42)
	NocturneUI.style_primary_brass_button(_close_btn, 22, 10, 12)
	_close_btn.pressed.connect(_close)
	footer.add_child(_close_btn)


func _make_slider_row(label_text: String, bus_name: StringName) -> Dictionary:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 4)
	var top := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	NocturneUI.apply_font(lbl, NocturneUI.font_body(), 13, NocturneUI.BONE)
	top.add_child(lbl)
	var pct := Label.new()
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	NocturneUI.apply_font(pct, NocturneUI.font_mono(), 12, NocturneUI.BRASS)
	top.add_child(pct)
	box.add_child(top)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value_changed.connect(func(v: float) -> void:
		AudioManager.set_bus_volume_linear(bus_name, v)
		pct.text = "%d%%" % roundi(v * 100.0)
	)
	box.add_child(slider)
	return {"row": box, "slider": slider, "pct": pct}


func _on_toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_sync_values()


func _on_reset_defaults() -> void:
	AudioManager.reset_audio_defaults()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	_sync_values()


func _sync_values() -> void:
	if _master_slider == null:
		return
	var m := AudioManager.get_bus_volume_linear(&"Master")
	var mu := AudioManager.get_bus_volume_linear(&"Music")
	var sf := AudioManager.get_bus_volume_linear(&"SFX")
	_master_slider.set_value_no_signal(m)
	_master_pct.text = "%d%%" % roundi(m * 100.0)
	_music_slider.set_value_no_signal(mu)
	_music_pct.text = "%d%%" % roundi(mu * 100.0)
	_sfx_slider.set_value_no_signal(sf)
	_sfx_pct.text = "%d%%" % roundi(sf * 100.0)
	_mute_btn.text = NocturneLoc.t("on") if AudioManager.is_muted else NocturneLoc.t("off")
	var is_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	_fullscreen_btn.text = NocturneLoc.t("on") if is_fs else NocturneLoc.t("off")
	if _lang_btn != null:
		_lang_btn.text = NocturneLoc.t("lang_name") + "  ▸"
