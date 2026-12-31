extends Control

signal choice_selected(choice: Dictionary)

const NocturneUI := preload("res://ui/nocturne_ui.gd")
const NocturneLoc := preload("res://ui/nocturne_loc.gd")

const CARD_WIDTH := 260.0
const CARD_HEIGHT := 360.0

@onready var backdrop: ColorRect = $Backdrop
@onready var title_label: Label = $CenterContainer/VBox/Title
@onready var header_rule_slot: CenterContainer = $CenterContainer/VBox/HeaderRuleSlot
@onready var subtitle_label: Label = $CenterContainer/VBox/Subtitle
@onready var cards_row: HBoxContainer = $CenterContainer/VBox/CardsRow
@onready var hint_row: HBoxContainer = $CenterContainer/VBox/HintRow

var _choices: Array = []
var _card_buttons: Array[Button] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = NocturneUI.get_theme()
	backdrop.color = NocturneUI.SCRIM

	NocturneUI.apply_font(title_label, NocturneUI.font_display(), 30, NocturneUI.BRASS_BRIGHT)
	title_label.add_theme_color_override(&"font_outline_color", Color(0.02, 0.015, 0.03, 0.92))
	title_label.add_theme_constant_override(&"outline_size", 2)
	NocturneUI.apply_font(subtitle_label, NocturneUI.font_body(), 13, NocturneUI.BONE_MUTED)

	var rule := NocturneUI.make_ornate_header_rule(420.0, NocturneUI.BRASS)
	header_rule_slot.add_child(rule)

	EventBus.language_changed.connect(_on_language_changed)
	_apply_locale()
	visible = false


func _on_language_changed(_locale: String) -> void:
	_apply_locale()
	if visible and not _choices.is_empty():
		var focused_idx := 0
		for i in _card_buttons.size():
			if _card_buttons[i].has_focus():
				focused_idx = i
				break
		_rebuild_cards(focused_idx)


func _apply_locale() -> void:
	title_label.text = NocturneLoc.t("lvl_title")
	subtitle_label.text = NocturneLoc.t("lvl_sub")
	_build_hint_row()


func _build_hint_row() -> void:
	for ch in hint_row.get_children():
		ch.queue_free()
	for k in ["1", "2", "3"]:
		hint_row.add_child(NocturneUI.make_keycap(k, 10, false))
	var tail := Label.new()
	tail.text = NocturneLoc.t("lvl_hint")
	tail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	NocturneUI.apply_font(tail, NocturneUI.font_body(), 12, NocturneUI.BONE_DIM)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override(&"margin_left", 4)
	pad.add_child(tail)
	hint_row.add_child(pad)


func show_choices(choices: Array) -> void:
	_choices = choices
	_apply_locale()
	visible = true
	_rebuild_cards(0)


func _rebuild_cards(focus_index: int) -> void:
	_card_buttons.clear()
	for child in cards_row.get_children():
		child.queue_free()

	for i in _choices.size():
		var choice: Dictionary = _choices[i] as Dictionary
		var btn := _build_card(i, choice)
		cards_row.add_child(btn)
		_card_buttons.append(btn)

	# Wire smooth horizontal keyboard/gamepad focus wrap
	for i in _card_buttons.size():
		var prev_idx := (i - 1 + _card_buttons.size()) % _card_buttons.size()
		var next_idx := (i + 1) % _card_buttons.size()
		if _card_buttons[prev_idx].is_inside_tree():
			_card_buttons[i].focus_neighbor_left = _card_buttons[prev_idx].get_path()
		if _card_buttons[next_idx].is_inside_tree():
			_card_buttons[i].focus_neighbor_right = _card_buttons[next_idx].get_path()

	if not _card_buttons.is_empty():
		var target := clampi(focus_index, 0, _card_buttons.size() - 1)
		_card_buttons[target].call_deferred(&"grab_focus")


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key_ev := event as InputEventKey
		var idx := -1
		if key_ev.keycode == KEY_1 or key_ev.keycode == KEY_KP_1:
			idx = 0
		elif key_ev.keycode == KEY_2 or key_ev.keycode == KEY_KP_2:
			idx = 1
		elif key_ev.keycode == KEY_3 or key_ev.keycode == KEY_KP_3:
			idx = 2
		if idx >= 0 and idx < _choices.size():
			get_viewport().set_input_as_handled()
			_pick(idx)


func _build_card(index: int, choice: Dictionary) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(CARD_WIDTH, CARD_HEIGHT)
	btn.focus_mode = Control.FOCUS_ALL

	var raw_accent: Color = choice.get("accent", NocturneUI.BRASS) as Color
	var muted_accent := raw_accent.lerp(NocturneUI.BRASS_BRIGHT, 0.35)
	var kind: StringName = StringName(str(choice.get("kind", "passive")))

	# Unified tarnished brass tarot/relic plate framing
	var normal := NocturneUI.make_vellum_style(
		Color(0.086, 0.075, 0.114, 0.96),
		NocturneUI.BRASS_BORDER,
		0,
		0
	)
	var hover := NocturneUI.make_vellum_style(
		Color(0.133, 0.118, 0.172, 0.98),
		NocturneUI.BRASS_BRIGHT,
		0,
		0
	)
	hover.set_border_width_all(2)
	var focus := NocturneUI.make_vellum_style(
		Color(0.125, 0.110, 0.165, 0.98),
		NocturneUI.BRASS_BRIGHT,
		0,
		0
	)
	focus.set_border_width_all(2)
	var pressed := NocturneUI.make_vellum_style(
		Color(0.176, 0.149, 0.215, 0.99),
		Color("#F5DCA9"),
		0,
		0
	)
	pressed.set_border_width_all(2)

	btn.add_theme_stylebox_override(&"normal", normal)
	btn.add_theme_stylebox_override(&"hover", hover)
	btn.add_theme_stylebox_override(&"focus", focus)
	btn.add_theme_stylebox_override(&"pressed", pressed)

	# Delicate inner brass hairline border
	var inner_frame := Panel.new()
	inner_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner_frame.offset_left = 10.0
	inner_frame.offset_right = -10.0
	inner_frame.offset_top = 10.0
	inner_frame.offset_bottom = -10.0
	inner_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inner_style := NocturneUI.make_flat_style(Color.TRANSPARENT, Color(NocturneUI.BRASS.r, NocturneUI.BRASS.g, NocturneUI.BRASS.b, 0.16), 1, 0, 0, 0)
	inner_frame.add_theme_stylebox_override(&"panel", inner_style)
	btn.add_child(inner_frame)

	var brackets := NocturneUI.attach_corner_brackets(btn, NocturneUI.BRASS, 14.0, 6.0, 1.4, true)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override(&"margin_left", 24)
	margin.add_theme_constant_override(&"margin_right", 24)
	margin.add_theme_constant_override(&"margin_top", 22)
	margin.add_theme_constant_override(&"margin_bottom", 22)
	btn.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override(&"separation", 10)
	margin.add_child(vbox)

	# Top row: subtle accented category badge + keycap
	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(top_row)

	var badge := Label.new()
	badge.text = str(choice.get("badge", "SEAL")).to_upper()
	badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	NocturneUI.apply_font(badge, NocturneUI.font_mono(), 10, muted_accent)
	top_row.add_child(badge)

	var keycap := NocturneUI.make_keycap(str(index + 1), 10, false)
	top_row.add_child(keycap)

	# Drawn circular occult sigil icon
	var sigil_wrap := CenterContainer.new()
	sigil_wrap.custom_minimum_size = Vector2(0, 98)
	sigil_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(sigil_wrap)

	var sigil := _RelicSigil.new()
	sigil.custom_minimum_size = Vector2(86, 86)
	sigil.sigil_kind = kind
	sigil.accent_color = muted_accent
	sigil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sigil_wrap.add_child(sigil)

	var title := Label.new()
	title.text = str(choice.get("title", "Unknown Seal"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	NocturneUI.apply_font(title, NocturneUI.font_display(), 18, NocturneUI.BONE)
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = str(choice.get("subtitle", "")).to_upper().replace("->", "→")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	NocturneUI.apply_font(sub, NocturneUI.font_mono(), 11, NocturneUI.BRASS)
	vbox.add_child(sub)

	var rule_wrap := CenterContainer.new()
	rule_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule_wrap.add_child(NocturneUI.make_ornate_header_rule(136.0, NocturneUI.BRASS_MUTED))
	vbox.add_child(rule_wrap)

	var desc := Label.new()
	desc.text = str(choice.get("description", ""))
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	NocturneUI.apply_font(desc, NocturneUI.font_body(), 13, NocturneUI.BONE_MUTED)
	vbox.add_child(desc)

	var action_lbl := Label.new()
	action_lbl.text = NocturneLoc.t("lvl_awaken")
	action_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	action_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	NocturneUI.apply_font(action_lbl, NocturneUI.font_display(), 11, NocturneUI.BRASS_MUTED)
	vbox.add_child(action_lbl)

	# Sync highlight state for keyboard focus and mouse hover
	var update_state := func() -> void:
		var active := btn.has_focus() or btn.is_hovered()
		brackets.set(&"bracket_color", NocturneUI.BRASS_BRIGHT if active else NocturneUI.BRASS)
		brackets.queue_redraw()
		inner_style.border_color = Color(NocturneUI.BRASS.r, NocturneUI.BRASS.g, NocturneUI.BRASS.b, 0.34 if active else 0.16)
		action_lbl.add_theme_color_override(&"font_color", NocturneUI.BRASS_BRIGHT if active else NocturneUI.BRASS_MUTED)
		title.add_theme_color_override(&"font_color", Color("#FFF8EB") if active else NocturneUI.BONE)
		var kc_style := keycap.get_theme_stylebox(&"panel") as StyleBoxFlat
		if kc_style != null:
			kc_style.border_color = NocturneUI.BRASS_BRIGHT if active else Color(0.55, 0.45, 0.28, 0.45)
			kc_style.bg_color = Color(0.24, 0.18, 0.10, 0.94) if active else Color(0.11, 0.095, 0.145, 0.92)
		var kc_lbl := keycap.get_child(0) as Label
		if kc_lbl != null:
			kc_lbl.add_theme_color_override(&"font_color", NocturneUI.BRASS_BRIGHT if active else NocturneUI.BONE)
	btn.focus_entered.connect(update_state)
	btn.focus_exited.connect(update_state)
	btn.mouse_entered.connect(update_state)
	btn.mouse_exited.connect(update_state)

	btn.pressed.connect(_pick.bind(index))
	return btn


func _pick(index: int) -> void:
	if index < 0 or index >= _choices.size():
		return
	var chosen: Dictionary = _choices[index]
	visible = false
	_choices.clear()
	_card_buttons.clear()
	choice_selected.emit(chosen)


class _RelicSigil:
	extends Control

	var sigil_kind: StringName = &"passive"
	var accent_color: Color = Color("#C9A66B")

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.46
		var brass := Color("#C9A66B")
		var brass_soft := Color(brass.r, brass.g, brass.b, 0.34)
		var acc_glow := Color(accent_color.r, accent_color.g, accent_color.b, 0.14)

		# Concentric tarot medallion rings
		draw_circle(c, r * 0.90, acc_glow)
		draw_arc(c, r * 0.94, 0.0, TAU, 48, brass_soft, 1.1)
		draw_arc(c, r * 0.78, 0.0, TAU, 44, Color(accent_color.r, accent_color.g, accent_color.b, 0.65), 1.3)

		# 4 cardinal tick marks on outer ring
		for ang in [0.0, PI * 0.5, PI, PI * 1.5]:
			var dir := Vector2(cos(ang), sin(ang))
			draw_line(c + dir * (r * 0.78), c + dir * (r * 0.99), brass, 1.3)

		match sigil_kind:
			&"weapon":
				# Slender occult blade + crescent halo
				draw_arc(c, r * 0.52, -PI * 0.85, PI * 0.35, 24, accent_color, 1.8)
				draw_line(c + Vector2(-r * 0.42, r * 0.42), c + Vector2(r * 0.46, -r * 0.46), Color("#E6DBC8"), 2.0)
				draw_line(c + Vector2(-r * 0.30, r * 0.06), c + Vector2(-r * 0.06, r * 0.30), brass, 2.0)
				draw_circle(c + Vector2(r * 0.46, -r * 0.46), 2.4, accent_color)
			&"offering":
				# Crimson offering diamond drop inside ritual seal
				var drop := PackedVector2Array([
					c + Vector2(0, -r * 0.52),
					c + Vector2(r * 0.32, r * 0.06),
					c + Vector2(0, r * 0.48),
					c + Vector2(-r * 0.32, r * 0.06),
				])
				draw_colored_polygon(drop, Color(accent_color.r, accent_color.g, accent_color.b, 0.35))
				drop.append(drop[0])
				draw_polyline(drop, accent_color, 1.8)
				draw_arc(c + Vector2(0, r * 0.04), r * 0.48, PI * 0.15, PI * 0.85, 18, brass, 1.4)
			_:
				# Eight-point passive relic star
				var outer := r * 0.54
				var inner := r * 0.19
				var pts := PackedVector2Array()
				for i in 8:
					var a := -PI * 0.5 + float(i) * PI * 0.25
					var rad := outer if (i % 2 == 0) else inner
					pts.append(c + Vector2(cos(a), sin(a)) * rad)
				draw_colored_polygon(pts, Color(accent_color.r, accent_color.g, accent_color.b, 0.25))
				pts.append(pts[0])
				draw_polyline(pts, accent_color, 1.5)
				draw_circle(c, r * 0.11, Color("#E6DBC8"))
