extends Control

const NocturneUI := preload("res://ui/nocturne_ui.gd")
const NocturneLoc := preload("res://ui/nocturne_loc.gd")

const SKILL_SLOT_SIZE := 62.0
const SKILL_COL_WIDTH := 96.0
const POTION_SLOT_SIZE := 52.0
const BOSS_BAR_WIDTH := 420.0

@onready var vignette: ColorRect = $Vignette
@onready var xp_bar: ProgressBar = $XPBar
@onready var level_label: Label = $TopMargin/TopBar/LeftColumn/LevelLabel
@onready var seals_caption: Label = $TopMargin/TopBar/LeftColumn/SealsCaption
@onready var equipment_row: HFlowContainer = $TopMargin/TopBar/LeftColumn/EquipmentRow
@onready var stage_label: Label = $TopMargin/TopBar/CenterColumn/StageLabel
@onready var timer_label: Label = $TopMargin/TopBar/CenterColumn/TimerLabel
@onready var kills_label: Label = $TopMargin/TopBar/RightColumn/KillsLabel
@onready var bgm_label: Label = $TopMargin/TopBar/RightColumn/BgmLabel
@onready var hp_bar: ProgressBar = $BottomMargin/BottomBar/BottomLeft/HPBox/HPBar
@onready var hp_label: Label = $BottomMargin/BottomBar/BottomLeft/HPBox/HPLabel
@onready var dash_bar: ProgressBar = $BottomMargin/BottomBar/BottomLeft/DashBox/DashBar
@onready var dash_label: Label = $BottomMargin/BottomBar/BottomLeft/DashBox/DashLabel
@onready var hint_label: Label = $BottomMargin/BottomBar/BottomLeft/HintLabel
@onready var skill_bar_row: HBoxContainer = $BottomMargin/BottomBar/SkillBarRow
@onready var potion_row: HBoxContainer = $BottomMargin/BottomBar/BottomRight/PotionRow

var _skill_slot_widgets: Array[Dictionary] = []
var _potion_slot_widgets: Dictionary = {}

var _hp_ratio: float = 1.0
var _pulse_time: float = 0.0
var _last_danger: float = -1.0
var _stage_duration: float = 60.0
var _objective_override: String = ""
var _objective_mode: StringName = &""
var _minion_remaining: int = 0
var _minion_total: int = 0
var _current_stage: StageData = null
var _last_dash_ratio: float = 1.0
var _last_boss_raw_name: String = ""
var _last_boss_skill_raw: String = ""
var _last_skill_slots: Array = []
var _last_skill_active: Array[bool] = [false, false, false]
var _last_skill_rem: Array[float] = [0.0, 0.0, 0.0]
var _last_skill_tot: Array[float] = [1.0, 1.0, 1.0]
var _last_timer_text: String = ""
var _boss_phase_text: String = ""

var _boss_box: VBoxContainer
var _boss_name_label: Label
var _boss_phase_label: Label
var _boss_hp_bar: ProgressBar
var _boss_hp_value_label: Label
var _boss_skill_banner: Control
var _boss_skill_label: Label
var _boss_skill_timer: float = 0.0


func _ready() -> void:
	theme = NocturneUI.get_theme()
	_apply_typography_and_bars()

	EventBus.player_hp_changed.connect(_on_hp_changed)
	EventBus.player_xp_changed.connect(_on_xp_changed)
	EventBus.player_dash_changed.connect(_on_dash_changed)
	EventBus.equipment_changed.connect(_on_equipment_changed)
	EventBus.player_skills_changed.connect(_on_skills_changed)
	EventBus.player_skill_cooldown_changed.connect(_on_skill_cooldown_changed)
	EventBus.language_changed.connect(_on_language_changed)
	GameManager.kill_count_changed.connect(_on_kill_count_changed)
	PlayerProgress.progress_changed.connect(_sync_potions)

	_setup_boss_hud()
	_setup_skill_bar_slots()
	_setup_potion_slots()
	_apply_locale()
	_on_kill_count_changed(GameManager.kill_count)
	_sync_potions()


func _on_language_changed(_locale: String) -> void:
	_apply_locale()


func _apply_locale() -> void:
	seals_caption.text = NocturneLoc.t("hud_active_seals")
	hint_label.text = NocturneLoc.t("hud_controls_hint")
	kills_label.text = NocturneLoc.tf("hud_exorcised", [GameManager.kill_count])

	if _current_stage != null:
		stage_label.text = "%s · %s" % [NocturneLoc.tf("hud_level_prefix", [_current_stage.stage_number]), _current_stage.stage_name.to_upper()]
	else:
		stage_label.text = "%s · MIDNIGHT SHRINE" % NocturneLoc.tf("hud_level_prefix", [1])

	_refresh_objective_override()
	_on_dash_changed(_last_dash_ratio)
	_sync_potions()

	if _last_boss_raw_name != "":
		var parsed := _parse_boss_name(_last_boss_raw_name)
		if str(parsed["phase"]) != "":
			_boss_phase_text = str(parsed["phase"])
		if _boss_name_label != null:
			_boss_name_label.text = str(parsed["name"])
		if _boss_phase_label != null and _boss_phase_text != "":
			_boss_phase_label.text = _boss_phase_text
	if _last_boss_skill_raw != "" and _boss_skill_timer > 0.0 and _boss_skill_label != null:
		_boss_skill_label.text = _localize_boss_skill(_last_boss_skill_raw)

	if not _last_skill_slots.is_empty():
		_on_skills_changed(_last_skill_slots)
		for i in mini(_skill_slot_widgets.size(), 3):
			_on_skill_cooldown_changed(i, _last_skill_rem[i], _last_skill_tot[i], _last_skill_active[i])
	else:
		for i in _skill_slot_widgets.size():
			var name_lbl: Label = _skill_slot_widgets[i]["name"] as Label
			if name_lbl != null:
				name_lbl.text = NocturneLoc.tf("hud_slot", [i + 1])


func _apply_typography_and_bars() -> void:
	var disp_f := NocturneUI.font_display()
	var body_f := NocturneUI.font_body()
	var mono_f := NocturneUI.font_mono()

	NocturneUI.apply_font(level_label, disp_f, 20, NocturneUI.BRASS_BRIGHT)
	NocturneUI.apply_font(seals_caption, mono_f, 10, NocturneUI.BONE_DIM)
	NocturneUI.apply_font(stage_label, mono_f, 11, NocturneUI.BONE_MUTED)
	NocturneUI.apply_font(timer_label, mono_f, 22, NocturneUI.BONE)
	NocturneUI.apply_font(kills_label, disp_f, 16, NocturneUI.CRIMSON_BRIGHT)
	NocturneUI.apply_font(bgm_label, body_f, 11, NocturneUI.BONE_DIM)
	NocturneUI.apply_font(hint_label, body_f, 11, Color(NocturneUI.BONE_MUTED.r, NocturneUI.BONE_MUTED.g, NocturneUI.BONE_MUTED.b, 0.72))
	NocturneUI.apply_font(hp_label, mono_f, 12, NocturneUI.BONE)
	NocturneUI.apply_font(dash_label, mono_f, 10, NocturneUI.SPECTRAL)

	# Slim XP hairline bar
	var xp_bg := NocturneUI.make_flat_style(Color(NocturneUI.BG_VOID.r, NocturneUI.BG_VOID.g, NocturneUI.BG_VOID.b, 0.96), Color.TRANSPARENT, 0, 0, 0, 0)
	xp_bg.border_width_bottom = 1
	xp_bg.border_color = Color(NocturneUI.BRASS.r, NocturneUI.BRASS.g, NocturneUI.BRASS.b, 0.16)
	var xp_fill := NocturneUI.make_flat_style(NocturneUI.ARCANE, Color.TRANSPARENT, 0, 0, 0, 0)
	xp_bar.add_theme_stylebox_override(&"background", xp_bg)
	xp_bar.add_theme_stylebox_override(&"fill", xp_fill)

	# Slim vitality bar (crimson fill inside hairline brass frame)
	var hp_bg := NocturneUI.make_flat_style(Color(0.043, 0.039, 0.063, 0.94), NocturneUI.BRASS_HAIRLINE, 1, 0, 0, 0)
	var hp_fill := NocturneUI.make_flat_style(NocturneUI.CRIMSON, Color.TRANSPARENT, 0, 0, 0, 0)
	hp_fill.border_width_top = 1
	hp_fill.border_color = NocturneUI.CRIMSON_BRIGHT
	hp_bar.add_theme_stylebox_override(&"background", hp_bg)
	hp_bar.add_theme_stylebox_override(&"fill", hp_fill)

	# Slim spectral dash bar
	var dash_bg := NocturneUI.make_flat_style(Color(0.043, 0.039, 0.063, 0.94), NocturneUI.BRASS_HAIRLINE, 1, 0, 0, 0)
	var dash_fill := NocturneUI.make_flat_style(NocturneUI.SPECTRAL, Color.TRANSPARENT, 0, 0, 0, 0)
	dash_bar.add_theme_stylebox_override(&"background", dash_bg)
	dash_bar.add_theme_stylebox_override(&"fill", dash_fill)


func _setup_boss_hud() -> void:
	var center_col := $TopMargin/TopBar/CenterColumn as VBoxContainer
	if center_col == null:
		return

	_boss_box = VBoxContainer.new()
	_boss_box.name = "BossEncounterBox"
	_boss_box.visible = false
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.add_theme_constant_override(&"separation", 4)
	center_col.add_child(_boss_box)

	var top_gap := Control.new()
	top_gap.custom_minimum_size = Vector2(0, 4)
	top_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.add_child(top_gap)

	var header := HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override(&"separation", 8)
	_boss_box.add_child(header)

	_boss_name_label = Label.new()
	_boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	NocturneUI.apply_font(_boss_name_label, NocturneUI.font_display(), 15, NocturneUI.BONE)
	_boss_name_label.add_theme_color_override(&"font_outline_color", Color(0.03, 0.025, 0.045, 0.92))
	_boss_name_label.add_theme_constant_override(&"outline_size", 2)
	header.add_child(_boss_name_label)

	var phase_sep := Label.new()
	phase_sep.text = "◆"
	phase_sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	NocturneUI.apply_font(phase_sep, NocturneUI.font_display(), 9, NocturneUI.BRASS_MUTED)
	header.add_child(phase_sep)

	_boss_phase_label = Label.new()
	_boss_phase_label.text = "PHASE 1"
	_boss_phase_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	NocturneUI.apply_font(_boss_phase_label, NocturneUI.font_mono(), 10, NocturneUI.BRASS)
	_boss_phase_label.add_theme_color_override(&"font_outline_color", Color(0.03, 0.025, 0.045, 0.9))
	_boss_phase_label.add_theme_constant_override(&"outline_size", 1)
	header.add_child(_boss_phase_label)

	# Dark-iron framed vitality bar with tiny brass end-caps and tick marks
	var bar_wrap := Control.new()
	bar_wrap.custom_minimum_size = Vector2(BOSS_BAR_WIDTH, 14)
	bar_wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.add_child(bar_wrap)

	_boss_hp_bar = ProgressBar.new()
	_boss_hp_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_boss_hp_bar.offset_left = 4.0
	_boss_hp_bar.offset_right = -4.0
	_boss_hp_bar.offset_top = 1.0
	_boss_hp_bar.offset_bottom = -1.0
	_boss_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_hp_bar.show_percentage = false
	var bg := NocturneUI.make_flat_style(Color(0.045, 0.035, 0.06, 0.94), NocturneUI.BRASS_BORDER, 1, 0, 0, 0)
	var fill := NocturneUI.make_flat_style(NocturneUI.CRIMSON, Color.TRANSPARENT, 0, 0, 0, 0)
	fill.border_width_top = 1
	fill.border_color = NocturneUI.CRIMSON_BRIGHT
	_boss_hp_bar.add_theme_stylebox_override(&"background", bg)
	_boss_hp_bar.add_theme_stylebox_override(&"fill", fill)
	bar_wrap.add_child(_boss_hp_bar)

	var frame_overlay := _BossBarFrame.new()
	frame_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_wrap.add_child(frame_overlay)

	# Tabular HP readout beneath bar
	var meta_row := HBoxContainer.new()
	meta_row.custom_minimum_size = Vector2(BOSS_BAR_WIDTH, 14)
	meta_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	meta_row.alignment = BoxContainer.ALIGNMENT_END
	meta_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.add_child(meta_row)

	_boss_hp_value_label = Label.new()
	_boss_hp_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_boss_hp_value_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	NocturneUI.apply_font(_boss_hp_value_label, NocturneUI.font_mono(), 10, NocturneUI.BONE_MUTED)
	_boss_hp_value_label.add_theme_color_override(&"font_outline_color", Color(0.03, 0.025, 0.045, 0.9))
	_boss_hp_value_label.add_theme_constant_override(&"outline_size", 1)
	meta_row.add_child(_boss_hp_value_label)

	# Subtle tapered skill telegraph banner
	_boss_skill_banner = _TaperedTelegraph.new()
	_boss_skill_banner.custom_minimum_size = Vector2(360, 22)
	_boss_skill_banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_boss_skill_banner.visible = false
	_boss_skill_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.add_child(_boss_skill_banner)

	_boss_skill_label = Label.new()
	_boss_skill_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_boss_skill_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_skill_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_boss_skill_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	NocturneUI.apply_font(_boss_skill_label, NocturneUI.font_mono(), 10, NocturneUI.BONE)
	_boss_skill_label.add_theme_color_override(&"font_outline_color", Color(0.03, 0.025, 0.045, 0.9))
	_boss_skill_label.add_theme_constant_override(&"outline_size", 1)
	_boss_skill_banner.add_child(_boss_skill_label)


func set_minion_objective(remaining: int, total: int) -> void:
	_minion_remaining = remaining
	_minion_total = total
	_objective_mode = &"minions" if remaining > 0 else &"boss_awakening"
	_refresh_objective_override()


func _refresh_objective_override() -> void:
	match _objective_mode:
		&"minions":
			_objective_override = ("KROCO: %d / %d" if NocturneLoc.is_indonesian() else "MINIONS: %d / %d") % [_minion_remaining, _minion_total]
		&"boss_awakening":
			_objective_override = "BOSS BANGKIT" if NocturneLoc.is_indonesian() else "BOSS AWAKENING"
		&"boss":
			_objective_override = NocturneLoc.t("hud_defeat_boss")
		_:
			_objective_override = ""
	_last_timer_text = ""


func show_boss_bar(boss_name: String, max_hp: float) -> void:
	_objective_mode = &"boss"
	_last_boss_raw_name = boss_name
	_refresh_objective_override()
	if _boss_box != null:
		_boss_box.visible = true
	var parsed := _parse_boss_name(boss_name)
	_boss_phase_text = str(parsed["phase"])
	if _boss_name_label != null:
		_boss_name_label.text = str(parsed["name"])
	if _boss_phase_label != null:
		_boss_phase_label.text = _boss_phase_text
	if _boss_hp_bar != null:
		_boss_hp_bar.max_value = maxf(1.0, max_hp)
		_boss_hp_bar.value = max_hp
	if _boss_hp_value_label != null:
		_boss_hp_value_label.text = "%d / %d" % [roundi(max_hp), roundi(max_hp)]


func update_boss_hp(current: float, max_hp: float, boss_name: String) -> void:
	if " · " in boss_name or _last_boss_raw_name == "":
		_last_boss_raw_name = boss_name
	var parsed := _parse_boss_name(boss_name)
	var next_phase := str(parsed["phase"])
	if next_phase != "":
		_boss_phase_text = next_phase
	if _boss_name_label != null:
		_boss_name_label.text = str(parsed["name"])
	if _boss_phase_label != null and _boss_phase_text != "":
		_boss_phase_label.text = _boss_phase_text
	if _boss_hp_bar != null:
		_boss_hp_bar.max_value = maxf(1.0, max_hp)
		_boss_hp_bar.value = current
	if _boss_hp_value_label != null:
		_boss_hp_value_label.text = "%d / %d" % [ceili(maxf(0.0, current)), roundi(max_hp)]


func show_boss_skill(skill_name: String) -> void:
	_last_boss_skill_raw = skill_name
	if _boss_skill_label != null:
		_boss_skill_label.text = _localize_boss_skill(skill_name)
	if _boss_skill_banner != null:
		_boss_skill_banner.visible = true
	_boss_skill_timer = 2.4


func hide_boss_bar() -> void:
	if _boss_box != null:
		_boss_box.visible = false
	if _boss_skill_banner != null:
		_boss_skill_banner.visible = false
	_boss_skill_timer = 0.0
	_boss_phase_text = ""
	_last_boss_raw_name = ""
	_last_boss_skill_raw = ""
	_objective_mode = &""
	_refresh_objective_override()


func _parse_boss_name(raw_name: String) -> Dictionary:
	var trimmed := raw_name.strip_edges()
	var parts := trimmed.split(" · ", false)
	var base := parts[0].strip_edges().to_upper() if parts.size() > 0 else trimmed.to_upper()
	var phase := ""
	if parts.size() >= 2:
		phase = parts[1].strip_edges().to_upper()
	if NocturneLoc.is_indonesian():
		phase = phase.replace("FINAL PHASE", "FASE AKHIR").replace("PHASE ", "FASE ")
	else:
		phase = phase.replace("FASE AKHIR", "FINAL PHASE").replace("FASE ", "PHASE ")
	return {"name": base, "phase": phase}


func _localize_boss_skill(raw: String) -> String:
	var up := raw.strip_edges().to_upper()
	if NocturneLoc.is_indonesian():
		return up
	match up:
		"SKILL 1 · SLASH LURUS":
			return "STRAIGHT SLASH"
		"SKILL 2 · LOMPAT TERJANG":
			return "LEAPING LUNGE"
		"SKILL 3 · PEDANG TANAH (3 DETIK)":
			return "GROUND BLADE · 3S"
		"SKILL 4 · PUTARAN PARASIT":
			return "PARASITE SPIN"
		"SKILL 5 · TARIKAN PARASIT":
			return "PARASITE PULL"
		"EVOLUSI · FASE AKHIR BANGKIT!":
			return "EVOLUTION · FINAL PHASE AWAKENS"
		"PARASITE OVERLORD · FASE AKHIR BANGKIT!":
			return "FINAL PHASE AWAKENS"
		"SKILL 1 · SLASH BESAR & JAUH":
			return "GREAT CLEAVE"
		"SKILL 2 · EKOR BERDURI (5 DETIK)":
			return "THORNED TAIL · 5S"
		"SKILL 3 · TANGAN TANAH (STUN)":
			return "EARTH GRASP · STUN"
		"SKILL 5 · LASER BEAM MULUT (3 DETIK · SHIFT DODGE!)":
			return "ABYSSAL BEAM · 3S · DASH"
	if up.begins_with("SKILL 4 · SAPUAN PEDANG"):
		var paren_start := up.find("(")
		var dir_hint := "LEFT" if "KIRI" in up else ("RIGHT" if "KANAN" in up else "")
		if paren_start >= 0 and dir_hint != "":
			return "SWORD SWEEP · %s · DASH" % dir_hint
		return "SWORD SWEEP · DASH"
	return up.replace("FASE AKHIR", "FINAL PHASE").replace("FASE ", "PHASE ").replace("DETIK", "S").replace("BANGKIT!", "AWAKENS").replace("SHIFT DODGE!", "DASH")


func _setup_potion_slots() -> void:
	if potion_row == null:
		return
	for ch in potion_row.get_children():
		ch.queue_free()
	_potion_slot_widgets.clear()

	var defs: Array[Dictionary] = [
		{"id": &"health", "key": "Q", "loc_key": "hud_pot_heal", "tint": NocturneUI.CRIMSON_BRIGHT},
		{"id": &"fury", "key": "E", "loc_key": "hud_pot_fury", "tint": NocturneUI.BRASS_BRIGHT},
		{"id": &"ward", "key": "R", "loc_key": "hud_pot_ward", "tint": NocturneUI.BONE},
	]
	for d in defs:
		var slot_id: StringName = d["id"] as StringName
		var base_tint: Color = d["tint"] as Color
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override(&"separation", 5)
		col.custom_minimum_size = Vector2(POTION_SLOT_SIZE + 8.0, 0)

		var box_anchor := Control.new()
		box_anchor.custom_minimum_size = Vector2(POTION_SLOT_SIZE, POTION_SLOT_SIZE)
		box_anchor.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(box_anchor)

		var frame := Panel.new()
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := NocturneUI.make_flat_style(Color(NocturneUI.BG_OBSIDIAN.r, NocturneUI.BG_OBSIDIAN.g, NocturneUI.BG_OBSIDIAN.b, 0.90), NocturneUI.BRASS_HAIRLINE, 1, 0, 0, 0)
		frame.add_theme_stylebox_override(&"panel", style)
		box_anchor.add_child(frame)

		var glyph := _PotionGlyph.new()
		glyph.potion_kind = slot_id
		glyph.glyph_color = base_tint
		glyph.custom_minimum_size = Vector2(30, 30)
		glyph.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		glyph.offset_left = -15.0
		glyph.offset_right = 15.0
		glyph.offset_top = -14.0
		glyph.offset_bottom = 16.0
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(glyph)

		var keycap := NocturneUI.make_keycap(str(d["key"]), 10, false)
		keycap.position = Vector2(-5, -5)
		box_anchor.add_child(keycap)

		var lbl := Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = "%s ×0" % NocturneLoc.t(str(d["loc_key"]))
		NocturneUI.apply_font(lbl, NocturneUI.font_mono(), 10, NocturneUI.BONE_DIM)
		lbl.add_theme_color_override(&"font_outline_color", Color(0.03, 0.025, 0.045, 0.85))
		lbl.add_theme_constant_override(&"outline_size", 1)
		col.add_child(lbl)

		potion_row.add_child(col)
		_potion_slot_widgets[slot_id] = {
			"style": style,
			"glyph": glyph,
			"label": lbl,
			"keycap": keycap,
			"loc_key": str(d["loc_key"]),
			"tint": base_tint,
		}


func _sync_potions() -> void:
	if _potion_slot_widgets.is_empty():
		return
	for slot_id in [&"health", &"fury", &"ward"]:
		var w: Dictionary = _potion_slot_widgets.get(slot_id, {})
		if w.is_empty():
			continue
		var count: int = PlayerProgress.get_potion_count(slot_id)
		var active := count > 0
		var tint: Color = w["tint"] as Color
		var style: StyleBoxFlat = w["style"] as StyleBoxFlat
		var glyph := w["glyph"] as _PotionGlyph
		var lbl: Label = w["label"] as Label

		style.border_color = Color(tint.r, tint.g, tint.b, 0.56) if active else Color(0.35, 0.31, 0.28, 0.32)
		style.bg_color = Color(0.09, 0.075, 0.115, 0.92) if active else Color(0.055, 0.048, 0.072, 0.78)
		glyph.glyph_color = tint if active else Color(NocturneUI.BONE_DIM.r, NocturneUI.BONE_DIM.g, NocturneUI.BONE_DIM.b, 0.45)
		glyph.queue_redraw()
		lbl.text = "%s ×%d" % [NocturneLoc.t(str(w["loc_key"])), count]
		lbl.add_theme_color_override(&"font_color", NocturneUI.BONE if active else NocturneUI.BONE_DIM)


func set_stage_info(stage: StageData) -> void:
	if stage == null:
		return
	_current_stage = stage
	_stage_duration = stage.duration_seconds
	stage_label.text = "%s · %s" % [NocturneLoc.tf("hud_level_prefix", [stage.stage_number]), stage.stage_name.to_upper()]
	var muted_accent := stage.accent_color.lerp(NocturneUI.BONE_MUTED, 0.65)
	stage_label.add_theme_color_override(&"font_color", muted_accent)
	bgm_label.text = "♪ %s" % stage.bgm_title


func _process(delta: float) -> void:
	var next_timer: String
	if _objective_override != "":
		next_timer = _objective_override
	else:
		var elapsed := int(GameManager.elapsed_time)
		var target := int(_stage_duration)
		next_timer = "%02d:%02d / %02d:%02d" % [elapsed / 60, elapsed % 60, target / 60, target % 60]
	if next_timer != _last_timer_text:
		_last_timer_text = next_timer
		timer_label.text = next_timer

	if _boss_skill_timer > 0.0:
		_boss_skill_timer -= delta
		if _boss_skill_timer <= 0.0:
			if _boss_skill_label != null:
				_boss_skill_label.text = ""
			if _boss_skill_banner != null:
				_boss_skill_banner.visible = false

	if vignette != null and vignette.material is ShaderMaterial:
		var danger := 0.0
		if _hp_ratio < 0.35:
			_pulse_time += delta * 4.8
			var low_factor := (0.35 - _hp_ratio) / 0.35
			danger = clampf(low_factor * (0.55 + 0.45 * sin(_pulse_time)), 0.0, 1.0)
		if not is_equal_approx(danger, _last_danger):
			_last_danger = danger
			(vignette.material as ShaderMaterial).set_shader_parameter(&"danger_pulse", danger)


func _on_hp_changed(current: float, max_hp: float) -> void:
	_hp_ratio = current / maxf(1.0, max_hp)
	hp_bar.max_value = maxf(1.0, max_hp)
	hp_bar.value = current
	hp_label.text = "%d / %d" % [ceili(maxf(0.0, current)), roundi(max_hp)]


func _on_xp_changed(current: int, required: int, lvl: int) -> void:
	xp_bar.max_value = maxi(1, required)
	xp_bar.value = current
	level_label.text = "LV %d" % lvl


func _on_dash_changed(cooldown_ratio: float) -> void:
	_last_dash_ratio = cooldown_ratio
	dash_bar.value = cooldown_ratio * 100.0
	var is_ready := cooldown_ratio >= 0.99
	dash_label.text = NocturneLoc.t("hud_dash_ready") if is_ready else NocturneLoc.t("hud_recharging")
	dash_label.add_theme_color_override(&"font_color", NocturneUI.SPECTRAL if is_ready else NocturneUI.BONE_DIM)


func _on_kill_count_changed(total_kills: int) -> void:
	kills_label.text = NocturneLoc.tf("hud_exorcised", [total_kills])


func _on_equipment_changed(weapons: Array, passives: Array) -> void:
	for child in equipment_row.get_children():
		child.queue_free()

	var total := 0
	for entry in weapons:
		var data := entry["data"] as WeaponData
		var lvl := int(entry["level"])
		if data != null:
			equipment_row.add_child(_make_seal_tag(data.display_name, lvl, data.accent_color))
			total += 1

	for entry in passives:
		var data := entry["data"] as PassiveData
		var lvl := int(entry["level"])
		if data != null:
			equipment_row.add_child(_make_seal_tag(data.display_name, lvl, data.accent_color))
			total += 1

	seals_caption.visible = total > 0


func _make_seal_tag(item_name: String, lvl: int, accent: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 5)

	var tick := ColorRect.new()
	tick.custom_minimum_size = Vector2(2, 10)
	tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tick.color = accent.lerp(NocturneUI.BRASS, 0.55)
	row.add_child(tick)

	var name_lbl := Label.new()
	name_lbl.text = item_name
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	NocturneUI.apply_font(name_lbl, NocturneUI.font_body(), 11, NocturneUI.BONE_MUTED)
	name_lbl.add_theme_color_override(&"font_outline_color", Color(0.03, 0.025, 0.045, 0.85))
	name_lbl.add_theme_constant_override(&"outline_size", 1)
	row.add_child(name_lbl)

	var lvl_lbl := Label.new()
	lvl_lbl.text = "Lv.%d" % lvl
	lvl_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	NocturneUI.apply_font(lvl_lbl, NocturneUI.font_mono(), 10, NocturneUI.BRASS)
	lvl_lbl.add_theme_color_override(&"font_outline_color", Color(0.03, 0.025, 0.045, 0.85))
	lvl_lbl.add_theme_constant_override(&"outline_size", 1)
	row.add_child(lvl_lbl)
	return row


func _setup_skill_bar_slots() -> void:
	if skill_bar_row == null:
		return
	for ch in skill_bar_row.get_children():
		ch.queue_free()
	_skill_slot_widgets.clear()

	for i in 3:
		var col := VBoxContainer.new()
		col.custom_minimum_size = Vector2(SKILL_COL_WIDTH, 0)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override(&"separation", 4)

		var slot_anchor := Control.new()
		slot_anchor.custom_minimum_size = Vector2(SKILL_SLOT_SIZE, SKILL_SLOT_SIZE)
		slot_anchor.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		slot_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(slot_anchor)

		var frame := Panel.new()
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		frame.mouse_filter = Control.MOUSE_FILTER_PASS
		var style := NocturneUI.make_flat_style(
			Color(NocturneUI.BG_OBSIDIAN.r, NocturneUI.BG_OBSIDIAN.g, NocturneUI.BG_OBSIDIAN.b, 0.92),
			Color(0.35, 0.31, 0.28, 0.38),
			1,
			0,
			0,
			0
		)
		frame.add_theme_stylebox_override(&"panel", style)
		slot_anchor.add_child(frame)

		var brackets := NocturneUI.attach_corner_brackets(frame, Color(0.55, 0.45, 0.28, 0.35), 8.0, 2.0, 1.2, false)

		var glyph := _SkillGlyph.new()
		glyph.icon_kind = &"empty"
		glyph.glyph_color = Color(NocturneUI.BONE_DIM.r, NocturneUI.BONE_DIM.g, NocturneUI.BONE_DIM.b, 0.45)
		glyph.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		glyph.offset_left = -20.0
		glyph.offset_right = 20.0
		glyph.offset_top = -20.0
		glyph.offset_bottom = 20.0
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(glyph)

		# Dimmed gold cooldown fill overlay rising from the bottom
		var cd_overlay := ColorRect.new()
		cd_overlay.anchor_left = 0.0
		cd_overlay.anchor_right = 1.0
		cd_overlay.anchor_top = 1.0
		cd_overlay.anchor_bottom = 1.0
		cd_overlay.offset_left = 1.0
		cd_overlay.offset_right = -1.0
		cd_overlay.offset_bottom = -1.0
		cd_overlay.color = Color(NocturneUI.BRASS_MUTED.r, NocturneUI.BRASS_MUTED.g, NocturneUI.BRASS_MUTED.b, 0.30)
		cd_overlay.visible = false
		cd_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(cd_overlay)

		var cd_center := Label.new()
		cd_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cd_center.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cd_center.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cd_center.visible = false
		cd_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		NocturneUI.apply_font(cd_center, NocturneUI.font_mono(), 14, NocturneUI.BRASS_BRIGHT)
		cd_center.add_theme_color_override(&"font_outline_color", Color(0.03, 0.025, 0.045, 0.95))
		cd_center.add_theme_constant_override(&"outline_size", 3)
		frame.add_child(cd_center)

		# Bottom-center ready/active tick inside the square
		var tick := ColorRect.new()
		tick.anchor_left = 0.5
		tick.anchor_right = 0.5
		tick.anchor_top = 1.0
		tick.anchor_bottom = 1.0
		tick.offset_left = -10.0
		tick.offset_right = 10.0
		tick.offset_top = -3.0
		tick.offset_bottom = -1.0
		tick.color = NocturneUI.SPECTRAL
		tick.visible = false
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(tick)

		var keycap := NocturneUI.make_keycap(str(i + 1), 10, false)
		keycap.position = Vector2(-5, -5)
		slot_anchor.add_child(keycap)

		var name_lbl := Label.new()
		name_lbl.text = "Empty Slot"
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.clip_text = true
		name_lbl.custom_minimum_size = Vector2(SKILL_COL_WIDTH, 0)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		NocturneUI.apply_font(name_lbl, NocturneUI.font_body_semibold(), 10, NocturneUI.BONE_DIM)
		name_lbl.add_theme_color_override(&"font_outline_color", Color(0.03, 0.025, 0.045, 0.85))
		name_lbl.add_theme_constant_override(&"outline_size", 1)
		col.add_child(name_lbl)

		var status_lbl := Label.new()
		status_lbl.text = "--"
		status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		NocturneUI.apply_font(status_lbl, NocturneUI.font_mono(), 10, NocturneUI.BONE_DIM)
		status_lbl.add_theme_color_override(&"font_outline_color", Color(0.03, 0.025, 0.045, 0.85))
		status_lbl.add_theme_constant_override(&"outline_size", 1)
		col.add_child(status_lbl)

		skill_bar_row.add_child(col)
		_skill_slot_widgets.append({
			"frame": frame,
			"style": style,
			"brackets": brackets,
			"glyph": glyph,
			"cd_overlay": cd_overlay,
			"cd_center": cd_center,
			"tick": tick,
			"keycap": keycap,
			"name": name_lbl,
			"status": status_lbl,
			"accent": NocturneUI.BRASS,
			"empty": true,
			"disabled": false,
		})


func _on_skills_changed(skill_slots: Array) -> void:
	_last_skill_slots = skill_slots.duplicate(true)
	if _skill_slot_widgets.is_empty():
		_setup_skill_bar_slots()
	for i in mini(skill_slots.size(), _skill_slot_widgets.size()):
		var entry: Dictionary = skill_slots[i] as Dictionary
		var w: Dictionary = _skill_slot_widgets[i]
		var is_empty: bool = bool(entry.get("empty", true))
		var is_disabled: bool = bool(entry.get("disabled", false))
		var icon_kind: StringName = StringName(str(entry.get("icon_kind", "empty")))
		var is_temp: bool = bool(entry.get("is_temporary", false))
		w["empty"] = is_empty
		w["disabled"] = is_disabled

		var frame: Panel = w["frame"] as Panel
		var style: StyleBoxFlat = w["style"] as StyleBoxFlat
		var brackets: Control = w["brackets"] as Control
		var glyph := w["glyph"] as _SkillGlyph
		var cd_overlay: ColorRect = w["cd_overlay"] as ColorRect
		var cd_center: Label = w["cd_center"] as Label
		var tick: ColorRect = w["tick"] as ColorRect
		var name_lbl: Label = w["name"] as Label
		var status_lbl: Label = w["status"] as Label

		if is_empty:
			style.bg_color = Color(0.055, 0.048, 0.072, 0.72)
			style.border_color = Color(0.35, 0.31, 0.28, 0.28)
			_set_bracket_color(brackets, Color(0.45, 0.38, 0.28, 0.22))
			glyph.icon_kind = &"empty"
			glyph.glyph_color = Color(NocturneUI.BONE_DIM.r, NocturneUI.BONE_DIM.g, NocturneUI.BONE_DIM.b, 0.42)
			glyph.queue_redraw()
			cd_overlay.visible = false
			cd_center.visible = false
			tick.visible = false
			frame.tooltip_text = ""
			name_lbl.text = NocturneLoc.tf("hud_slot", [i + 1])
			name_lbl.add_theme_color_override(&"font_color", NocturneUI.BONE_DIM)
			status_lbl.text = "--"
			status_lbl.add_theme_color_override(&"font_color", NocturneUI.BONE_DIM)
		elif is_disabled:
			var raw_reason: String = str(entry.get("disabled_label", "Belum tersedia untuk Grace"))
			var reason := _localize_disabled_reason(raw_reason)
			style.bg_color = Color(0.055, 0.048, 0.072, 0.78)
			style.border_color = Color(0.38, 0.34, 0.30, 0.40)
			_set_bracket_color(brackets, Color(0.48, 0.40, 0.30, 0.28))
			glyph.icon_kind = &"locked"
			glyph.glyph_color = Color(NocturneUI.BONE_DIM.r, NocturneUI.BONE_DIM.g, NocturneUI.BONE_DIM.b, 0.78)
			glyph.queue_redraw()
			cd_overlay.visible = false
			cd_center.visible = false
			tick.visible = false
			frame.tooltip_text = "%s — %s" % [str(entry.get("name", "Skill")), reason]
			name_lbl.text = NocturneLoc.t("hud_locked")
			name_lbl.add_theme_color_override(&"font_color", NocturneUI.BONE_DIM)
			status_lbl.text = NocturneLoc.t("hud_locked_upper")
			status_lbl.add_theme_color_override(&"font_color", NocturneUI.BONE_DIM)
		else:
			var sk_name: String = str(entry.get("name", "Skill"))
			frame.tooltip_text = sk_name
			glyph.icon_kind = icon_kind
			w["accent"] = NocturneUI.BRASS_BRIGHT if is_temp else NocturneUI.BRASS
			name_lbl.text = sk_name
			name_lbl.add_theme_color_override(&"font_color", NocturneUI.BRASS_BRIGHT if is_temp else NocturneUI.BONE)
			var rem: float = float(entry.get("remaining", 0.0))
			var tot: float = maxf(0.1, float(entry.get("cooldown", 1.0)))
			_last_skill_rem[i] = rem
			_last_skill_tot[i] = tot
			_last_skill_active[i] = false
			_apply_skill_slot_cd(w, rem, tot, false)


func _on_skill_cooldown_changed(slot_index: int, remaining: float, total: float, is_active: bool) -> void:
	if slot_index < 0 or slot_index >= _skill_slot_widgets.size():
		return
	_last_skill_rem[slot_index] = remaining
	_last_skill_tot[slot_index] = total
	_last_skill_active[slot_index] = is_active
	var w: Dictionary = _skill_slot_widgets[slot_index]
	if bool(w.get("empty", true)) or bool(w.get("disabled", false)):
		return
	_apply_skill_slot_cd(w, remaining, total, is_active)


func _apply_skill_slot_cd(w: Dictionary, remaining: float, total: float, is_active: bool) -> void:
	var style: StyleBoxFlat = w["style"] as StyleBoxFlat
	var brackets: Control = w["brackets"] as Control
	var glyph := w["glyph"] as _SkillGlyph
	var cd_overlay: ColorRect = w["cd_overlay"] as ColorRect
	var cd_center: Label = w["cd_center"] as Label
	var tick: ColorRect = w["tick"] as ColorRect
	var status_lbl: Label = w["status"] as Label

	var safe_tot: float = maxf(0.1, total)
	if is_active:
		style.bg_color = Color(0.16, 0.13, 0.09, 0.96)
		style.border_color = NocturneUI.BRASS_BRIGHT
		_set_bracket_color(brackets, NocturneUI.BRASS_BRIGHT)
		glyph.glyph_color = NocturneUI.BRASS_BRIGHT
		glyph.queue_redraw()
		cd_overlay.visible = false
		cd_center.visible = false
		tick.visible = true
		tick.color = NocturneUI.BRASS_BRIGHT
		status_lbl.text = NocturneLoc.t("hud_active")
		status_lbl.add_theme_color_override(&"font_color", NocturneUI.BRASS_BRIGHT)
	elif remaining > 0.02:
		var ratio := clampf(remaining / safe_tot, 0.0, 1.0)
		style.bg_color = Color(0.06, 0.052, 0.08, 0.92)
		style.border_color = Color(NocturneUI.BRASS_MUTED.r, NocturneUI.BRASS_MUTED.g, NocturneUI.BRASS_MUTED.b, 0.55)
		_set_bracket_color(brackets, Color(NocturneUI.BRASS_MUTED.r, NocturneUI.BRASS_MUTED.g, NocturneUI.BRASS_MUTED.b, 0.45))
		glyph.glyph_color = Color(NocturneUI.BONE_MUTED.r, NocturneUI.BONE_MUTED.g, NocturneUI.BONE_MUTED.b, 0.42)
		glyph.queue_redraw()
		cd_overlay.visible = true
		cd_overlay.anchor_top = 1.0 - ratio
		cd_overlay.offset_top = 1.0 if ratio >= 0.99 else 0.0
		cd_center.visible = true
		cd_center.text = "%.1fs" % remaining
		tick.visible = false
		status_lbl.text = "%.1fs" % remaining
		status_lbl.add_theme_color_override(&"font_color", NocturneUI.BRASS)
	else:
		style.bg_color = Color(0.09, 0.078, 0.118, 0.94)
		style.border_color = NocturneUI.BRASS_BORDER
		_set_bracket_color(brackets, NocturneUI.BRASS_BRIGHT)
		glyph.glyph_color = NocturneUI.BONE
		glyph.queue_redraw()
		cd_overlay.visible = false
		cd_center.visible = false
		tick.visible = true
		tick.color = NocturneUI.SPECTRAL
		status_lbl.text = NocturneLoc.t("hud_ready")
		status_lbl.add_theme_color_override(&"font_color", NocturneUI.SPECTRAL)


func _set_bracket_color(brackets: Control, col: Color) -> void:
	if brackets == null:
		return
	brackets.set(&"bracket_color", col)
	brackets.queue_redraw()


func _localize_disabled_reason(raw: String) -> String:
	if NocturneLoc.is_indonesian():
		return raw
	if "Grace" in raw and "Belum tersedia" in raw:
		return "Not yet available for Grace"
	return raw


class _BossBarFrame:
	extends Control

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var brass := Color("#C9A66B")
		var brass_hi := Color("#E2C48D")
		var tick_col := Color(0.788, 0.651, 0.420, 0.36)
		# Tiny brass end-caps
		var cap_pts_l := PackedVector2Array([Vector2(0, h * 0.5), Vector2(4, 1), Vector2(4, h - 1)])
		var cap_pts_r := PackedVector2Array([Vector2(w, h * 0.5), Vector2(w - 4, 1), Vector2(w - 4, h - 1)])
		draw_colored_polygon(cap_pts_l, brass_hi)
		draw_colored_polygon(cap_pts_r, brass_hi)
		draw_line(Vector2(4, 0), Vector2(4, h), brass, 1.4)
		draw_line(Vector2(w - 4, 0), Vector2(w - 4, h), brass, 1.4)
		# Subtle quarter ticks along the bar
		for frac in [0.25, 0.5, 0.75]:
			var tx := lerpf(4.0, w - 4.0, frac)
			draw_line(Vector2(tx, 1), Vector2(tx, 4), tick_col, 1.0)
			draw_line(Vector2(tx, h - 4), Vector2(tx, h - 1), tick_col, 1.0)


class _TaperedTelegraph:
	extends Control

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var taper := 22.0
		var poly := PackedVector2Array([
			Vector2(0, h * 0.5),
			Vector2(taper, 0),
			Vector2(w - taper, 0),
			Vector2(w, h * 0.5),
			Vector2(w - taper, h),
			Vector2(taper, h),
		])
		draw_colored_polygon(poly, Color(0.18, 0.055, 0.075, 0.72))
		var line_col := Color(0.788, 0.290, 0.337, 0.58)
		draw_line(Vector2(taper, 0.5), Vector2(w - taper, 0.5), line_col, 1.0)
		draw_line(Vector2(taper, h - 0.5), Vector2(w - taper, h - 0.5), line_col, 1.0)


class _SkillGlyph:
	extends Control

	var icon_kind: StringName = &"empty"
	var glyph_color: Color = Color("#E6DBC8")

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.42
		var col := glyph_color
		var dim := Color(col.r, col.g, col.b, col.a * 0.42)
		match icon_kind:
			&"dash_slash":
				# Diagonal iaido slash arc + tapered blade streak
				draw_line(c + Vector2(-r, r * 0.85), c + Vector2(r * 0.95, -r * 0.95), col, 2.2)
				draw_line(c + Vector2(-r * 0.65, r * 0.9), c + Vector2(r * 0.65, -r * 0.35), dim, 1.3)
				draw_arc(c + Vector2(-r * 0.15, r * 0.1), r * 0.82, -PI * 0.82, -PI * 0.12, 18, dim, 1.4)
				var guard := PackedVector2Array([
					c + Vector2(-r * 0.58, r * 0.28),
					c + Vector2(-r * 0.24, r * 0.62),
				])
				draw_polyline(guard, col, 2.0)
				draw_circle(c + Vector2(r * 0.95, -r * 0.95), 2.0, col)
			&"whirl_360":
				# Twin vortex crescent arcs + central occult spark
				draw_arc(c, r * 0.82, -PI * 0.85, -PI * 0.08, 20, col, 2.0)
				draw_arc(c, r * 0.82, PI * 0.15, PI * 0.92, 20, col, 2.0)
				draw_arc(c, r * 0.50, -PI * 0.35, PI * 0.45, 16, dim, 1.3)
				draw_arc(c, r * 0.50, PI * 0.65, PI * 1.45, 16, dim, 1.3)
				var sr := r * 0.26
				var star := PackedVector2Array([
					c + Vector2(0, -sr), c + Vector2(sr * 0.32, -sr * 0.32),
					c + Vector2(sr, 0), c + Vector2(sr * 0.32, sr * 0.32),
					c + Vector2(0, sr), c + Vector2(-sr * 0.32, sr * 0.32),
					c + Vector2(-sr, 0), c + Vector2(-sr * 0.32, -sr * 0.32),
				])
				draw_colored_polygon(star, col)
			&"parry", &"parry_counter":
				# Crescent ward + vertical counter-blade
				draw_arc(c, r * 0.78, -PI * 0.72, PI * 0.72, 24, col, 2.0)
				draw_line(c + Vector2(0, -r * 0.92), c + Vector2(0, r * 0.92), col, 2.0)
				draw_line(c + Vector2(-r * 0.38, r * 0.22), c + Vector2(r * 0.38, r * 0.22), col, 1.8)
				draw_arc(c, r * 0.52, -PI * 0.55, PI * 0.55, 16, dim, 1.2)
			&"locked":
				# Minimalist occult padlock
				draw_arc(c + Vector2(0, -r * 0.18), r * 0.34, PI, TAU, 16, col, 1.8)
				var body := Rect2(c + Vector2(-r * 0.52, -r * 0.18), Vector2(r * 1.04, r * 0.88))
				draw_rect(body, col, false, 1.8)
				draw_circle(c + Vector2(0, r * 0.18), 2.1, col)
				draw_line(c + Vector2(0, r * 0.24), c + Vector2(0, r * 0.48), col, 1.6)
			_:
				# Empty quiet diamond cross
				var dr := r * 0.32
				var pts := PackedVector2Array([
					c + Vector2(0, -dr), c + Vector2(dr, 0),
					c + Vector2(0, dr), c + Vector2(-dr, 0),
					c + Vector2(0, -dr),
				])
				draw_polyline(pts, dim, 1.2)
				draw_line(c + Vector2(-r * 0.55, 0), c + Vector2(r * 0.55, 0), dim, 1.0)
				draw_line(c + Vector2(0, -r * 0.55), c + Vector2(0, r * 0.55), dim, 1.0)


class _PotionGlyph:
	extends Control

	var potion_kind: StringName = &"health"
	var glyph_color: Color = Color("#C94A56")

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.42
		var col := glyph_color
		var fill := Color(col.r, col.g, col.b, col.a * 0.26)
		match potion_kind:
			&"health":
				# Apothecary flask
				draw_line(c + Vector2(-r * 0.28, -r * 0.88), c + Vector2(r * 0.28, -r * 0.88), col, 1.8)
				draw_line(c + Vector2(-r * 0.20, -r * 0.88), c + Vector2(-r * 0.20, -r * 0.34), col, 1.6)
				draw_line(c + Vector2(r * 0.20, -r * 0.88), c + Vector2(r * 0.20, -r * 0.34), col, 1.6)
				var bulb_c := c + Vector2(0, r * 0.22)
				draw_circle(bulb_c, r * 0.58, fill)
				draw_arc(bulb_c, r * 0.62, 0.0, TAU, 22, col, 1.7)
				draw_line(c + Vector2(-r * 0.36, r * 0.14), c + Vector2(r * 0.36, r * 0.14), col, 1.2)
			&"fury":
				# Occult brass flame
				var flame := PackedVector2Array([
					c + Vector2(0, -r * 0.92),
					c + Vector2(r * 0.44, -r * 0.22),
					c + Vector2(r * 0.56, r * 0.30),
					c + Vector2(r * 0.28, r * 0.78),
					c + Vector2(0, r * 0.88),
					c + Vector2(-r * 0.28, r * 0.78),
					c + Vector2(-r * 0.56, r * 0.30),
					c + Vector2(-r * 0.44, -r * 0.22),
				])
				draw_colored_polygon(flame, fill)
				flame.append(flame[0])
				draw_polyline(flame, col, 1.7)
				draw_line(c + Vector2(0, -r * 0.20), c + Vector2(0, r * 0.55), col, 1.5)
			_:
				# Ward kite shield
				var shield := PackedVector2Array([
					c + Vector2(0, -r * 0.85),
					c + Vector2(r * 0.68, -r * 0.54),
					c + Vector2(r * 0.56, r * 0.26),
					c + Vector2(0, r * 0.88),
					c + Vector2(-r * 0.56, r * 0.26),
					c + Vector2(-r * 0.68, -r * 0.54),
				])
				draw_colored_polygon(shield, fill)
				shield.append(shield[0])
				draw_polyline(shield, col, 1.7)
				draw_line(c + Vector2(0, -r * 0.42), c + Vector2(0, r * 0.48), col, 1.2)
				draw_line(c + Vector2(-r * 0.30, -r * 0.04), c + Vector2(r * 0.30, -r * 0.04), col, 1.2)
