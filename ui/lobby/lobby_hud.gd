extends Control

signal guild_card_requested()

const NocturneUI := preload("res://ui/nocturne_ui.gd")
const NocturneLoc := preload("res://ui/nocturne_loc.gd")

const PANEL_BG := Color(0.06, 0.052, 0.082, 0.88)
const CONTRACT_COMPLETE_COLOR := Color("#A8D4AD")

var _location_title: String = ""
var _has_custom_location: bool = false
var _town_title: Label
var _mission_label: Label
var _license_prefix_label: Label
var _guild_label: Label
var _gold_label: Label
var _card_button: Button
var _card_text_label: Label


func _ready() -> void:
	theme = NocturneUI.get_theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	PlayerProgress.progress_changed.connect(_refresh)
	EventBus.language_changed.connect(_on_language_changed)
	_refresh()


func set_location_title(title_text: String) -> void:
	_has_custom_location = true
	_location_title = title_text
	if _town_title != null:
		_town_title.text = _location_title


func _on_language_changed(_locale: String) -> void:
	_refresh()


func _build_ui() -> void:
	for ch in get_children():
		ch.queue_free()

	var top_margin := MarginContainer.new()
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_margin.add_theme_constant_override(&"margin_left", 20)
	top_margin.add_theme_constant_override(&"margin_top", 14)
	top_margin.add_theme_constant_override(&"margin_right", 20)
	add_child(top_margin)

	var top_bar := HBoxContainer.new()
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_theme_constant_override(&"separation", 16)
	top_margin.add_child(top_bar)

	# --- Top-Left Location & Active Contract Strip ---
	var left_panel := _make_obsidian_strip()
	left_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top_bar.add_child(left_panel)

	var left_pad := MarginContainer.new()
	left_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_pad.add_theme_constant_override(&"margin_left", 16)
	left_pad.add_theme_constant_override(&"margin_top", 10)
	left_pad.add_theme_constant_override(&"margin_right", 18)
	left_pad.add_theme_constant_override(&"margin_bottom", 10)
	left_panel.add_child(left_pad)

	var left_col := VBoxContainer.new()
	left_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_col.add_theme_constant_override(&"separation", 5)
	left_pad.add_child(left_col)

	_town_title = Label.new()
	_town_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_town_title.text = _location_title if _has_custom_location else NocturneLoc.t("lobby_default_loc")
	NocturneUI.apply_font(_town_title, NocturneUI.font_display(), 16, NocturneUI.BRASS_BRIGHT)
	left_col.add_child(_town_title)

	left_col.add_child(NocturneUI.make_hairline(NocturneUI.BRASS_HAIRLINE))

	_mission_label = Label.new()
	_mission_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mission_label.text = NocturneLoc.t("lobby_contract_none")
	NocturneUI.apply_font(_mission_label, NocturneUI.font_body(), 12, NocturneUI.BONE_MUTED)
	left_col.add_child(_mission_label)

	# Expanding empty center so the town view stays completely unobstructed
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(spacer)

	# --- Top-Right Guild License, Gold & Guild Card Strip ---
	var right_panel := _make_obsidian_strip()
	right_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top_bar.add_child(right_panel)

	var right_pad := MarginContainer.new()
	right_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_pad.add_theme_constant_override(&"margin_left", 16)
	right_pad.add_theme_constant_override(&"margin_top", 10)
	right_pad.add_theme_constant_override(&"margin_right", 16)
	right_pad.add_theme_constant_override(&"margin_bottom", 8)
	right_panel.add_child(right_pad)

	var right_col := VBoxContainer.new()
	right_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_col.add_theme_constant_override(&"separation", 6)
	right_pad.add_child(right_col)

	var stats_row := HBoxContainer.new()
	stats_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_row.alignment = BoxContainer.ALIGNMENT_END
	stats_row.add_theme_constant_override(&"separation", 12)
	right_col.add_child(stats_row)

	var license_box := HBoxContainer.new()
	license_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	license_box.add_theme_constant_override(&"separation", 6)
	stats_row.add_child(license_box)

	_license_prefix_label = Label.new()
	_license_prefix_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_license_prefix_label.text = "Guild License:"
	NocturneUI.apply_font(_license_prefix_label, NocturneUI.font_body(), 12, NocturneUI.BONE_MUTED)
	license_box.add_child(_license_prefix_label)

	_guild_label = Label.new()
	_guild_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guild_label.text = "F-Rank · Lv.1"
	NocturneUI.apply_font(_guild_label, NocturneUI.font_mono(), 12, NocturneUI.BONE)
	license_box.add_child(_guild_label)

	var v_rule := NocturneUI.make_hairline(NocturneUI.BRASS_HAIRLINE, true)
	v_rule.custom_minimum_size = Vector2(1, 16)
	v_rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stats_row.add_child(v_rule)

	_gold_label = Label.new()
	_gold_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gold_label.text = "150 Gold"
	NocturneUI.apply_font(_gold_label, NocturneUI.font_mono(), 13, NocturneUI.BRASS_BRIGHT)
	stats_row.add_child(_gold_label)

	right_col.add_child(NocturneUI.make_hairline(NocturneUI.BRASS_HAIRLINE))

	var action_row := HBoxContainer.new()
	action_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	action_row.alignment = BoxContainer.ALIGNMENT_END
	right_col.add_child(action_row)

	_card_button = Button.new()
	_card_button.focus_mode = Control.FOCUS_NONE
	_card_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_card_button.custom_minimum_size = Vector2(138, 26)
	_card_button.add_theme_stylebox_override(&"normal", NocturneUI.make_flat_style(Color.TRANSPARENT, Color.TRANSPARENT, 0, 1, 6, 2))
	_card_button.add_theme_stylebox_override(&"hover", NocturneUI.make_flat_style(Color(0.788, 0.651, 0.420, 0.12), NocturneUI.BRASS_HAIRLINE, 1, 1, 6, 2))
	_card_button.add_theme_stylebox_override(&"pressed", NocturneUI.make_flat_style(Color(0.788, 0.651, 0.420, 0.20), NocturneUI.BRASS, 1, 1, 6, 2))
	_card_button.add_theme_stylebox_override(&"focus", NocturneUI.make_flat_style(Color.TRANSPARENT, Color.TRANSPARENT, 0, 1, 6, 2))
	_card_button.pressed.connect(func() -> void: guild_card_requested.emit())
	_card_button.mouse_entered.connect(func() -> void:
		if _card_text_label != null:
			_card_text_label.add_theme_color_override(&"font_color", NocturneUI.BRASS_BRIGHT)
	)
	_card_button.mouse_exited.connect(func() -> void:
		if _card_text_label != null:
			_card_text_label.add_theme_color_override(&"font_color", NocturneUI.BONE_MUTED)
	)
	action_row.add_child(_card_button)

	var btn_inner := HBoxContainer.new()
	btn_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn_inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn_inner.alignment = BoxContainer.ALIGNMENT_END
	btn_inner.add_theme_constant_override(&"separation", 8)
	_card_button.add_child(btn_inner)

	_card_text_label = Label.new()
	_card_text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_text_label.text = NocturneLoc.t("lobby_guild_card")
	_card_text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	NocturneUI.apply_font(_card_text_label, NocturneUI.font_display(), 11, NocturneUI.BONE_MUTED)
	btn_inner.add_child(_card_text_label)

	var keycap := NocturneUI.make_keycap("C", 10, false)
	keycap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn_inner.add_child(keycap)


func _make_obsidian_strip() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := NocturneUI.make_flat_style(PANEL_BG, NocturneUI.BRASS_HAIRLINE, 1, 0, 0, 0)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	style.shadow_size = 12
	style.shadow_offset = Vector2(0, 4)
	panel.add_theme_stylebox_override(&"panel", style)
	NocturneUI.attach_corner_brackets(panel, NocturneUI.BRASS, 10.0, 0.0, 1.2, false)
	return panel


func _refresh() -> void:
	if _gold_label == null or _guild_label == null or _mission_label == null:
		return

	if _town_title != null and not _has_custom_location:
		_town_title.text = NocturneLoc.t("lobby_default_loc")

	if _card_text_label != null:
		_card_text_label.text = NocturneLoc.t("lobby_guild_card")

	_gold_label.text = NocturneLoc.tf("gold_suffix", [PlayerProgress.gold])

	var rank: Dictionary = PlayerProgress.get_guild_rank_info()
	var rank_code := str(rank.get("code", "F-Rank"))
	var rank_col: Color = rank.get("color", NocturneUI.BONE) as Color
	var full_license := NocturneLoc.tf("lobby_guild_license", [rank_code, PlayerProgress.guild_level])
	var split_idx := full_license.find(": ")
	if split_idx >= 0 and _license_prefix_label != null:
		_license_prefix_label.text = full_license.substr(0, split_idx + 1)
		_guild_label.text = full_license.substr(split_idx + 2)
	else:
		if _license_prefix_label != null:
			_license_prefix_label.text = ""
		_guild_label.text = full_license
	_guild_label.add_theme_color_override(&"font_color", rank_col.lightened(0.14))

	if PlayerProgress.active_mission.is_empty():
		_mission_label.text = NocturneLoc.t("lobby_contract_none")
		_mission_label.add_theme_color_override(&"font_color", NocturneUI.BONE_MUTED)
	else:
		var m: Dictionary = PlayerProgress.active_mission
		var prog: int = int(m.get("progress", 0))
		var goal: int = int(m.get("goal", 1))
		var m_title := str(m.get("title", "Sealed Contract"))
		if prog >= goal:
			_mission_label.text = NocturneLoc.tf("lobby_contract_done", [m_title])
			_mission_label.add_theme_color_override(&"font_color", CONTRACT_COMPLETE_COLOR)
		else:
			_mission_label.text = NocturneLoc.tf("lobby_contract_prog", [
				m_title,
				prog,
				goal,
				int(m.get("reward_gold", 0)),
			])
			_mission_label.add_theme_color_override(&"font_color", NocturneUI.BRASS_BRIGHT)
