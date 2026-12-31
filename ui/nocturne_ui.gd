class_name NocturneUI
extends RefCounted

# --- Obsidian, Tarnished Brass, Bone Parchment & Blood Crimson Palette ---
const BG_VOID := Color("#0B0A10")
const BG_OBSIDIAN := Color("#121018")
const BG_VELLUM := Color("#16131D")
const BG_SURFACE_LOW := Color("#1B1823")
const BG_SURFACE_HIGH := Color("#25212E")
const SCRIM := Color(0.03, 0.025, 0.045, 0.84)

const BRASS := Color("#C9A66B")
const BRASS_BRIGHT := Color("#E2C48D")
const BRASS_MUTED := Color("#8A6D3B")
const BRASS_HAIRLINE := Color(0.788, 0.651, 0.420, 0.24)
const BRASS_BORDER := Color(0.788, 0.651, 0.420, 0.55)
const BRASS_FILL := Color("#9A7B45")
const BRASS_FILL_HOVER := Color("#B89454")
const BRASS_INK := Color("#130E07")

const BONE := Color("#E6DBC8")
const BONE_MUTED := Color("#B3A690")
const BONE_DIM := Color("#746B5E")

const CRIMSON := Color("#A62B38")
const CRIMSON_BRIGHT := Color("#C94A56")
const CRIMSON_DARK := Color("#4A1219")

const SPECTRAL := Color("#5EB0C8") # Strictly inside dash meter / ready icon
const ARCANE := Color("#9B84C9")   # Strictly inside XP hairline

const FONT_CINZEL_PATH := "res://assets/fonts/Cinzel.ttf"
const FONT_PROZA_REG_PATH := "res://assets/fonts/ProzaLibre-Regular.ttf"
const FONT_PROZA_SEMI_PATH := "res://assets/fonts/ProzaLibre-SemiBold.ttf"
const FONT_MONO_PATH := "res://assets/fonts/RedHatMono.ttf"

static var _font_cache: Dictionary = {}
static var _theme_cache: Theme = null


static func font_display() -> Font:
	return _get_font(FONT_CINZEL_PATH)


static func font_body() -> Font:
	return _get_font(FONT_PROZA_REG_PATH)


static func font_body_semibold() -> Font:
	return _get_font(FONT_PROZA_SEMI_PATH)


static func font_mono() -> Font:
	return _get_font(FONT_MONO_PATH)


static func _get_font(path: String) -> Font:
	if _font_cache.has(path):
		return _font_cache[path] as Font
	var f: Font = load(path) as Font
	if f != null:
		_font_cache[path] = f
	return f


static func apply_font(ctrl: Control, font: Font, size: int = -1, color: Variant = null) -> void:
	if ctrl == null or font == null:
		return
	ctrl.add_theme_font_override(&"font", font)
	if size > 0:
		ctrl.add_theme_font_size_override(&"font_size", size)
	if color is Color:
		ctrl.add_theme_color_override(&"font_color", color as Color)


static func get_theme() -> Theme:
	if _theme_cache != null:
		return _theme_cache
	var t := Theme.new()
	var body_f := font_body()
	var disp_f := font_display()
	var mono_f := font_mono()
	if body_f != null:
		t.default_font = body_f
		t.default_font_size = 14

	# Labels
	t.set_color(&"font_color", &"Label", BONE)
	if disp_f != null:
		t.set_font(&"font", &"HeaderLarge", disp_f)

	# Default Button: quiet dark-iron hairline button
	var btn_n := make_flat_style(BG_SURFACE_LOW, Color(0.54, 0.43, 0.23, 0.55), 1, 2, 14, 8)
	var btn_h := make_flat_style(BG_SURFACE_HIGH, BRASS, 1, 2, 14, 8)
	var btn_p := make_flat_style(Color("#2F2838"), BRASS_BRIGHT, 1, 2, 14, 8)
	var btn_d := make_flat_style(Color(0.09, 0.08, 0.12, 0.72), Color(0.32, 0.29, 0.26, 0.40), 1, 2, 14, 8)
	var btn_f := make_flat_style(Color.TRANSPARENT, BRASS, 1, 2, 14, 8)
	t.set_stylebox(&"normal", &"Button", btn_n)
	t.set_stylebox(&"hover", &"Button", btn_h)
	t.set_stylebox(&"pressed", &"Button", btn_p)
	t.set_stylebox(&"disabled", &"Button", btn_d)
	t.set_stylebox(&"focus", &"Button", btn_f)
	t.set_color(&"font_color", &"Button", BONE)
	t.set_color(&"font_hover_color", &"Button", BRASS_BRIGHT)
	t.set_color(&"font_focus_color", &"Button", BRASS_BRIGHT)
	t.set_color(&"font_pressed_color", &"Button", BRASS_BRIGHT)
	t.set_color(&"font_disabled_color", &"Button", BONE_DIM)
	if disp_f != null:
		t.set_font(&"font", &"Button", disp_f)
	t.set_font_size(&"font_size", &"Button", 13)

	# PanelContainer
	t.set_stylebox(&"panel", &"PanelContainer", make_vellum_style())

	# ProgressBar
	var pb_bg := make_flat_style(Color(0.05, 0.045, 0.075, 0.96), BRASS_HAIRLINE, 1, 0, 0, 0)
	var pb_fg := make_flat_style(BRASS, Color.TRANSPARENT, 0, 0, 0, 0)
	t.set_stylebox(&"background", &"ProgressBar", pb_bg)
	t.set_stylebox(&"fill", &"ProgressBar", pb_fg)

	# HSlider (antique brass track + diamond knob built via grabber image)
	var sl_bg := make_flat_style(Color(0.32, 0.27, 0.20, 0.55), Color.TRANSPARENT, 0, 0, 0, 0)
	sl_bg.content_margin_top = 2
	sl_bg.content_margin_bottom = 2
	var sl_fill := make_flat_style(BRASS, Color.TRANSPARENT, 0, 0, 0, 0)
	sl_fill.content_margin_top = 2
	sl_fill.content_margin_bottom = 2
	t.set_stylebox(&"slider", &"HSlider", sl_bg)
	t.set_stylebox(&"grabber_area", &"HSlider", sl_fill)
	t.set_stylebox(&"grabber_area_highlight", &"HSlider", make_flat_style(BRASS_BRIGHT, Color.TRANSPARENT, 0, 0, 0, 0))
	var knob := make_diamond_texture(16, BRASS_BRIGHT, BRASS_INK)
	var knob_h := make_diamond_texture(18, Color("#F5DCA9"), BRASS_INK)
	t.set_icon(&"grabber", &"HSlider", knob)
	t.set_icon(&"grabber_highlight", &"HSlider", knob_h)
	t.set_icon(&"grabber_disabled", &"HSlider", make_diamond_texture(14, BONE_DIM, BG_VOID))

	# Scrollbar subtle
	var sb_grab := make_flat_style(Color(0.788, 0.651, 0.420, 0.35), Color.TRANSPARENT, 0, 0, 0, 0)
	var sb_grab_h := make_flat_style(Color(0.788, 0.651, 0.420, 0.65), Color.TRANSPARENT, 0, 0, 0, 0)
	var sb_track := make_flat_style(Color(0.05, 0.045, 0.07, 0.5), Color.TRANSPARENT, 0, 0, 0, 0)
	t.set_stylebox(&"grabber", &"VScrollBar", sb_grab)
	t.set_stylebox(&"grabber_highlight", &"VScrollBar", sb_grab_h)
	t.set_stylebox(&"grabber_pressed", &"VScrollBar", sb_grab_h)
	t.set_stylebox(&"scroll", &"VScrollBar", sb_track)

	if mono_f != null:
		t.set_font(&"font", &"LineEdit", mono_f)

	_theme_cache = t
	return t


static func make_flat_style(
	bg: Color,
	border: Color,
	border_w: int = 1,
	radius: int = 2,
	pad_x: int = 10,
	pad_y: int = 6
) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


static func make_vellum_style(
	bg: Color = Color(0.086, 0.075, 0.114, 0.96),
	border: Color = BRASS_HAIRLINE,
	pad_x: int = 28,
	pad_y: int = 24
) -> StyleBoxFlat:
	var s := make_flat_style(bg, border, 1, 0, pad_x, pad_y)
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	s.shadow_size = 24
	s.shadow_offset = Vector2(0, 10)
	return s


static func style_primary_brass_button(btn: Button, pad_x: int = 20, pad_y: int = 10, font_size: int = 13) -> void:
	var n := make_flat_style(BRASS_FILL, BRASS_BRIGHT, 1, 1, pad_x, pad_y)
	var h := make_flat_style(BRASS_FILL_HOVER, Color("#F5DCA9"), 1, 1, pad_x, pad_y)
	var p := make_flat_style(BRASS_MUTED, BRASS, 1, 1, pad_x, pad_y)
	var f := make_flat_style(BRASS_FILL_HOVER, Color("#F5DCA9"), 1, 1, pad_x, pad_y)
	var d := make_flat_style(Color(0.14, 0.12, 0.17, 0.8), BRASS_HAIRLINE, 1, 1, pad_x, pad_y)
	btn.add_theme_stylebox_override(&"normal", n)
	btn.add_theme_stylebox_override(&"hover", h)
	btn.add_theme_stylebox_override(&"pressed", p)
	btn.add_theme_stylebox_override(&"focus", f)
	btn.add_theme_stylebox_override(&"disabled", d)
	btn.add_theme_color_override(&"font_color", BRASS_INK)
	btn.add_theme_color_override(&"font_hover_color", BRASS_INK)
	btn.add_theme_color_override(&"font_focus_color", BRASS_INK)
	btn.add_theme_color_override(&"font_pressed_color", BRASS_INK)
	btn.add_theme_color_override(&"font_disabled_color", BONE_DIM)
	apply_font(btn, font_display(), font_size)


static func style_quiet_button(btn: Button, pad_x: int = 16, pad_y: int = 9, font_size: int = 12) -> void:
	var n := make_flat_style(Color(0.10, 0.085, 0.135, 0.88), Color(0.54, 0.43, 0.23, 0.50), 1, 1, pad_x, pad_y)
	var h := make_flat_style(BG_SURFACE_HIGH, BRASS, 1, 1, pad_x, pad_y)
	var p := make_flat_style(Color("#2E2736"), BRASS_BRIGHT, 1, 1, pad_x, pad_y)
	var f := make_flat_style(Color(0.14, 0.12, 0.18, 0.94), BRASS, 1, 1, pad_x, pad_y)
	var d := make_flat_style(Color(0.08, 0.07, 0.11, 0.55), Color(0.35, 0.30, 0.25, 0.25), 1, 1, pad_x, pad_y)
	btn.add_theme_stylebox_override(&"normal", n)
	btn.add_theme_stylebox_override(&"hover", h)
	btn.add_theme_stylebox_override(&"pressed", p)
	btn.add_theme_stylebox_override(&"focus", f)
	btn.add_theme_stylebox_override(&"disabled", d)
	btn.add_theme_color_override(&"font_color", BONE)
	btn.add_theme_color_override(&"font_hover_color", BRASS_BRIGHT)
	btn.add_theme_color_override(&"font_focus_color", BRASS_BRIGHT)
	btn.add_theme_color_override(&"font_pressed_color", BRASS_BRIGHT)
	btn.add_theme_color_override(&"font_disabled_color", BONE_DIM)
	apply_font(btn, font_display(), font_size)


static func style_frameless_menu_button(btn: Button, font_size: int = 15, show_bottom_rule: bool = true) -> void:
	var n := StyleBoxFlat.new()
	n.bg_color = Color.TRANSPARENT
	n.border_color = BRASS_HAIRLINE if show_bottom_rule else Color.TRANSPARENT
	n.border_width_bottom = 1 if show_bottom_rule else 0
	n.content_margin_left = 4
	n.content_margin_right = 8
	n.content_margin_top = 11
	n.content_margin_bottom = 11

	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color(0.788, 0.651, 0.420, 0.07)
	h.border_color = Color(0.788, 0.651, 0.420, 0.55)
	h.border_width_bottom = 1

	var f := h.duplicate() as StyleBoxFlat
	f.bg_color = Color(0.788, 0.651, 0.420, 0.09)

	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.add_theme_stylebox_override(&"normal", n)
	btn.add_theme_stylebox_override(&"hover", h)
	btn.add_theme_stylebox_override(&"pressed", f)
	btn.add_theme_stylebox_override(&"focus", f)
	btn.add_theme_stylebox_override(&"disabled", n)
	btn.add_theme_color_override(&"font_color", BONE_MUTED)
	btn.add_theme_color_override(&"font_hover_color", BRASS_BRIGHT)
	btn.add_theme_color_override(&"font_focus_color", BRASS_BRIGHT)
	btn.add_theme_color_override(&"font_pressed_color", BRASS_BRIGHT)
	btn.add_theme_color_override(&"font_disabled_color", BONE_DIM)
	apply_font(btn, font_display(), font_size)

	# Keep base label text without duplicate diamonds if re-styled
	var raw := btn.text.trim_prefix("◆  ").trim_prefix("◇  ").trim_prefix("◆ ").trim_prefix("◇ ")
	btn.set_meta(&"raw_label", raw)
	btn.text = "◇  " + raw
	if not btn.has_meta(&"diamond_wired"):
		btn.set_meta(&"diamond_wired", true)
		var update_diamond := func() -> void:
			var label_text := str(btn.get_meta(&"raw_label", ""))
			var active := btn.has_focus() or btn.is_hovered()
			btn.text = ("◆  " if active else "◇  ") + label_text
			btn.add_theme_color_override(&"font_color", BRASS_BRIGHT if active else BONE_MUTED)
		btn.focus_entered.connect(update_diamond)
		btn.focus_exited.connect(update_diamond)
		btn.mouse_entered.connect(update_diamond)
		btn.mouse_exited.connect(update_diamond)


static func make_hairline(color: Color = BRASS_HAIRLINE, vertical: bool = false) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if vertical:
		r.custom_minimum_size = Vector2(1, 0)
	else:
		r.custom_minimum_size = Vector2(0, 1)
	return r


static func make_keycap(key_text: String, font_size: int = 11, highlight: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var border := BRASS if highlight else Color(0.55, 0.45, 0.28, 0.45)
	var bg := Color(0.22, 0.17, 0.10, 0.90) if highlight else Color(0.11, 0.095, 0.145, 0.92)
	p.add_theme_stylebox_override(&"panel", make_flat_style(bg, border, 1, 2, 6, 2))
	var lbl := Label.new()
	lbl.text = key_text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	apply_font(lbl, font_mono(), font_size, BRASS_BRIGHT if highlight else BONE)
	p.add_child(lbl)
	return p


static func attach_corner_brackets(parent: Control, color: Color = BRASS, arm_len: float = 14.0, inset: float = 6.0, line_w: float = 1.4, filigree: bool = true) -> Control:
	var existing := parent.get_node_or_null("NocturneCornerBrackets") as Control
	if existing != null:
		existing.queue_free()
	var overlay := _CornerBracketOverlay.new()
	overlay.name = "NocturneCornerBrackets"
	overlay.bracket_color = color
	overlay.arm_len = arm_len
	overlay.inset = inset
	overlay.line_w = line_w
	overlay.filigree = filigree
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.z_index = 2
	parent.add_child(overlay)
	return overlay


static func make_ornate_header_rule(width: float = 340.0, color: Color = BRASS) -> Control:
	var r := _DiamondRule.new()
	r.rule_color = color
	r.custom_minimum_size = Vector2(width, 12)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func make_seal_emblem(size_px: float = 44.0, kind: StringName = &"intact") -> Control:
	var e := _SealEmblem.new()
	e.custom_minimum_size = Vector2(size_px, size_px)
	e.kind = kind
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return e


static func make_diamond_texture(size_px: int, fill: Color, stroke: Color) -> ImageTexture:
	var img := Image.create(size_px, size_px, false, Image.FORMAT_RGBA8)
	var c := float(size_px - 1) * 0.5
	var r := c - 1.0
	for y in size_px:
		for x in size_px:
			var d := absf(float(x) - c) + absf(float(y) - c)
			if d <= r - 1.1:
				img.set_pixel(x, y, fill)
			elif d <= r + 0.35:
				img.set_pixel(x, y, stroke)
			else:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(img)


class _CornerBracketOverlay:
	extends Control
	var bracket_color: Color = Color("#C9A66B")
	var arm_len: float = 14.0
	var inset: float = 6.0
	var line_w: float = 1.4
	var filigree: bool = true

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 16.0 or h < 16.0:
			return
		var i := inset
		var a := arm_len
		var c := bracket_color
		var inner_sq := 4.5
		# Top-left
		draw_line(Vector2(i, i), Vector2(i + a, i), c, line_w)
		draw_line(Vector2(i, i), Vector2(i, i + a), c, line_w)
		# Top-right
		draw_line(Vector2(w - i, i), Vector2(w - i - a, i), c, line_w)
		draw_line(Vector2(w - i, i), Vector2(w - i, i + a), c, line_w)
		# Bottom-left
		draw_line(Vector2(i, h - i), Vector2(i + a, h - i), c, line_w)
		draw_line(Vector2(i, h - i), Vector2(i, h - i - a), c, line_w)
		# Bottom-right
		draw_line(Vector2(w - i, h - i), Vector2(w - i - a, h - i), c, line_w)
		draw_line(Vector2(w - i, h - i), Vector2(w - i, h - i - a), c, line_w)
		if filigree:
			var fc := Color(c.r, c.g, c.b, c.a * 0.72)
			draw_rect(Rect2(i, i, inner_sq, inner_sq), fc, false, 1.0)
			draw_rect(Rect2(w - i - inner_sq, i, inner_sq, inner_sq), fc, false, 1.0)
			draw_rect(Rect2(i, h - i - inner_sq, inner_sq, inner_sq), fc, false, 1.0)
			draw_rect(Rect2(w - i - inner_sq, h - i - inner_sq, inner_sq, inner_sq), fc, false, 1.0)


class _DiamondRule:
	extends Control
	var rule_color: Color = Color("#C9A66B")

	func _draw() -> void:
		var cy := size.y * 0.5
		var cx := size.x * 0.5
		var gap := 10.0
		var line_col := Color(rule_color.r, rule_color.g, rule_color.b, 0.36)
		draw_line(Vector2(0, cy), Vector2(cx - gap, cy), line_col, 1.0)
		draw_line(Vector2(cx + gap, cy), Vector2(size.x, cy), line_col, 1.0)
		var r := 4.0
		var pts := PackedVector2Array([
			Vector2(cx, cy - r),
			Vector2(cx + r, cy),
			Vector2(cx, cy + r),
			Vector2(cx - r, cy),
		])
		draw_colored_polygon(pts, rule_color)


class _SealEmblem:
	extends Control
	var kind: StringName = &"intact" # &"intact", &"shattered", &"wax"

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.44
		if kind == &"wax":
			draw_circle(c + Vector2(1, 3), r * 1.02, Color(0, 0, 0, 0.45))
			draw_circle(c, r, Color("#7A1D28"))
			draw_circle(c, r * 0.86, Color("#962633"))
			draw_arc(c, r * 0.72, 0.0, TAU, 32, Color(0.95, 0.72, 0.68, 0.35), 1.2)
			var sr := r * 0.46
			var star := PackedVector2Array([
				c + Vector2(0, -sr), c + Vector2(sr * 0.32, -sr * 0.32),
				c + Vector2(sr, 0), c + Vector2(sr * 0.32, sr * 0.32),
				c + Vector2(0, sr), c + Vector2(-sr * 0.32, sr * 0.32),
				c + Vector2(-sr, 0), c + Vector2(-sr * 0.32, -sr * 0.32),
			])
			draw_colored_polygon(star, Color("#E6DBC8"))
		elif kind == &"shattered":
			var col := Color("#C94A56")
			draw_arc(c + Vector2(-2, -1), r * 0.85, PI * 0.55, PI * 1.48, 24, col, 1.8)
			draw_arc(c + Vector2(2, 1), r * 0.85, -PI * 0.48, PI * 0.45, 24, col, 1.8)
			var crack := PackedVector2Array([
				c + Vector2(-3, -r * 0.85),
				c + Vector2(2, -r * 0.30),
				c + Vector2(-4, r * 0.15),
				c + Vector2(3, r * 0.85),
			])
			draw_polyline(crack, col, 1.6)
		else:
			var col := Color("#C9A66B")
			draw_circle(c, r * 0.92, Color(0.788, 0.651, 0.420, 0.08))
			draw_arc(c, r * 0.92, 0.0, TAU, 36, col, 1.6)
			draw_arc(c, r * 0.74, 0.0, TAU, 32, Color(col.r, col.g, col.b, 0.45), 1.0)
			var sr := r * 0.54
			var star := PackedVector2Array([
				c + Vector2(0, -sr), c + Vector2(sr * 0.30, -sr * 0.30),
				c + Vector2(sr, 0), c + Vector2(sr * 0.30, sr * 0.30),
				c + Vector2(0, sr), c + Vector2(-sr * 0.30, sr * 0.30),
				c + Vector2(-sr, 0), c + Vector2(-sr * 0.30, -sr * 0.30),
			])
			draw_colored_polygon(star, col)
