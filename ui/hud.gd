extends Control

@onready var vignette: ColorRect = $Vignette
@onready var xp_bar: ProgressBar = $XPBar
@onready var level_label: Label = $TopMargin/TopBar/LeftColumn/LevelLabel
@onready var equipment_row: HBoxContainer = $TopMargin/TopBar/LeftColumn/EquipmentRow
@onready var stage_label: Label = $TopMargin/TopBar/CenterColumn/StageLabel
@onready var timer_label: Label = $TopMargin/TopBar/CenterColumn/TimerLabel
@onready var kills_label: Label = $TopMargin/TopBar/RightColumn/KillsLabel
@onready var bgm_label: Label = $TopMargin/TopBar/RightColumn/BgmLabel
@onready var hp_bar: ProgressBar = $BottomMargin/BottomLeft/HPBox/HPBar
@onready var hp_label: Label = $BottomMargin/BottomLeft/HPBox/HPLabel
@onready var dash_bar: ProgressBar = $BottomMargin/BottomLeft/DashBox/DashBar
@onready var dash_label: Label = $BottomMargin/BottomLeft/DashBox/DashLabel
@onready var potion_label: Label = $BottomMargin/PotionRow/PotionLabel
@onready var skill_bar_row: HBoxContainer = get_node_or_null("BottomMargin/SkillBarRow")

var _skill_slot_widgets: Array[Dictionary] = []

var _hp_ratio: float = 1.0
var _pulse_time: float = 0.0
var _stage_duration: float = 60.0
var _objective_override: String = ""

var _boss_box: VBoxContainer
var _boss_name_label: Label
var _boss_hp_bar: ProgressBar
var _boss_skill_label: Label
var _boss_skill_timer: float = 0.0


func _ready() -> void:
	EventBus.player_hp_changed.connect(_on_hp_changed)
	EventBus.player_xp_changed.connect(_on_xp_changed)
	EventBus.player_dash_changed.connect(_on_dash_changed)
	EventBus.equipment_changed.connect(_on_equipment_changed)
	EventBus.player_skills_changed.connect(_on_skills_changed)
	EventBus.player_skill_cooldown_changed.connect(_on_skill_cooldown_changed)
	GameManager.kill_count_changed.connect(_on_kill_count_changed)
	PlayerProgress.progress_changed.connect(_sync_potions)
	_setup_boss_hud()
	_setup_skill_bar_slots()
	_on_kill_count_changed(GameManager.kill_count)
	_sync_potions()


func _setup_boss_hud() -> void:
	var center_col := $TopMargin/TopBar/CenterColumn as VBoxContainer
	if center_col == null:
		return
	_boss_box = VBoxContainer.new()
	_boss_box.visible = false
	_boss_box.add_theme_constant_override(&"separation", 4)
	center_col.add_child(_boss_box)

	_boss_name_label = Label.new()
	_boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name_label.add_theme_font_size_override(&"font_size", 14)
	_boss_name_label.add_theme_color_override(&"font_color", Color(0.95, 0.32, 0.56, 1.0))
	_boss_box.add_child(_boss_name_label)

	_boss_hp_bar = ProgressBar.new()
	_boss_hp_bar.custom_minimum_size = Vector2(360, 14)
	_boss_hp_bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.10, 0.05, 0.14, 0.92)
	bg.border_color = Color(0.75, 0.22, 0.88, 0.85)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(4)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.86, 0.16, 0.44, 1.0)
	fill.set_corner_radius_all(3)
	_boss_hp_bar.add_theme_stylebox_override(&"background", bg)
	_boss_hp_bar.add_theme_stylebox_override(&"fill", fill)
	_boss_box.add_child(_boss_hp_bar)

	_boss_skill_label = Label.new()
	_boss_skill_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_skill_label.add_theme_font_size_override(&"font_size", 12)
	_boss_skill_label.add_theme_color_override(&"font_color", Color(0.98, 0.82, 0.42, 1.0))
	_boss_box.add_child(_boss_skill_label)


func set_minion_objective(remaining: int, total: int) -> void:
	if remaining > 0:
		_objective_override = "Kalahkan Kroco: %d / %d tersisa" % [remaining, total]
	else:
		_objective_override = "BOSS FASE 1 MUNCUL!"


func show_boss_bar(boss_name: String, max_hp: float) -> void:
	_objective_override = "KALAHKAN BOSS!"
	if _boss_box != null:
		_boss_box.visible = true
	if _boss_name_label != null:
		_boss_name_label.text = boss_name
	if _boss_hp_bar != null:
		_boss_hp_bar.max_value = maxf(1.0, max_hp)
		_boss_hp_bar.value = max_hp


func update_boss_hp(current: float, max_hp: float, boss_name: String) -> void:
	if _boss_name_label != null:
		_boss_name_label.text = "%s  (%d / %d)" % [boss_name, ceili(current), roundi(max_hp)]
	if _boss_hp_bar != null:
		_boss_hp_bar.max_value = maxf(1.0, max_hp)
		_boss_hp_bar.value = current


func show_boss_skill(skill_name: String) -> void:
	if _boss_skill_label != null:
		_boss_skill_label.text = "⚡ %s" % skill_name
		_boss_skill_timer = 2.2


func hide_boss_bar() -> void:
	if _boss_box != null:
		_boss_box.visible = false
	_objective_override = ""


func _sync_potions() -> void:
	if potion_label == null:
		return
	potion_label.text = "[Q] Heal x%d  |  [E] Fury x%d  |  [R] Ward x%d" % [
		PlayerProgress.get_potion_count(&"health"),
		PlayerProgress.get_potion_count(&"fury"),
		PlayerProgress.get_potion_count(&"ward"),
	]


func set_stage_info(stage: StageData) -> void:
	if stage == null:
		return
	_stage_duration = stage.duration_seconds
	stage_label.text = "LEVEL %d · %s" % [stage.stage_number, stage.stage_name]
	stage_label.add_theme_color_override(&"font_color", stage.accent_color)
	bgm_label.text = "♪ %s" % stage.bgm_title


func _process(delta: float) -> void:
	if _objective_override != "":
		timer_label.text = _objective_override
	else:
		var elapsed := int(GameManager.elapsed_time)
		var target := int(_stage_duration)
		timer_label.text = "%02d:%02d / %02d:%02d" % [elapsed / 60, elapsed % 60, target / 60, target % 60]

	if _boss_skill_timer > 0.0:
		_boss_skill_timer -= delta
		if _boss_skill_timer <= 0.0 and _boss_skill_label != null:
			_boss_skill_label.text = ""

	if vignette != null and vignette.material is ShaderMaterial:
		var danger := 0.0
		if _hp_ratio < 0.35:
			_pulse_time += delta * 4.8
			var low_factor := (0.35 - _hp_ratio) / 0.35
			danger = clampf(low_factor * (0.55 + 0.45 * sin(_pulse_time)), 0.0, 1.0)
		(vignette.material as ShaderMaterial).set_shader_parameter(&"danger_pulse", danger)


func _on_hp_changed(current: float, max_hp: float) -> void:
	_hp_ratio = current / maxf(1.0, max_hp)
	hp_bar.max_value = maxf(1.0, max_hp)
	hp_bar.value = current
	hp_label.text = "%d / %d" % [ceili(current), roundi(max_hp)]


func _on_xp_changed(current: int, required: int, lvl: int) -> void:
	xp_bar.max_value = maxi(1, required)
	xp_bar.value = current
	level_label.text = "LV %d" % lvl


func _on_dash_changed(cooldown_ratio: float) -> void:
	dash_bar.value = cooldown_ratio * 100.0
	dash_label.text = "Shadow Step Ready" if cooldown_ratio >= 0.99 else "Recharging..."


func _on_kill_count_changed(total_kills: int) -> void:
	kills_label.text = "Exorcised: %d" % total_kills


func _on_equipment_changed(weapons: Array, passives: Array) -> void:
	for child in equipment_row.get_children():
		child.queue_free()

	for entry in weapons:
		var data := entry["data"] as WeaponData
		var lvl := int(entry["level"])
		if data != null:
			equipment_row.add_child(_make_badge(data.display_name, lvl, data.accent_color))

	for entry in passives:
		var data := entry["data"] as PassiveData
		var lvl := int(entry["level"])
		if data != null:
			equipment_row.add_child(_make_badge(data.display_name, lvl, data.accent_color))


func _make_badge(item_name: String, lvl: int, accent: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.06, 0.14, 0.85)
	style.border_color = accent
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 7
	style.content_margin_right = 7
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	panel.add_theme_stylebox_override(&"panel", style)

	var lbl := Label.new()
	lbl.text = "%s Lv.%d" % [item_name, lvl]
	lbl.add_theme_font_size_override(&"font_size", 12)
	lbl.add_theme_color_override(&"font_color", Color(0.92, 0.9, 0.98, 1.0))
	panel.add_child(lbl)
	return panel


func _setup_skill_bar_slots() -> void:
	if skill_bar_row == null:
		return
	for ch in skill_bar_row.get_children():
		ch.queue_free()
	_skill_slot_widgets.clear()

	for i in 3:
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(174, 56)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.08, 0.06, 0.14, 0.90)
		style.border_color = Color(0.42, 0.38, 0.54, 0.85)
		style.set_border_width_all(1)
		style.set_corner_radius_all(5)
		style.content_margin_left = 6
		style.content_margin_right = 6
		style.content_margin_top = 4
		style.content_margin_bottom = 4
		card.add_theme_stylebox_override(&"panel", style)

		var outer := VBoxContainer.new()
		outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		outer.add_theme_constant_override(&"separation", 3)
		card.add_child(outer)

		var top_row := HBoxContainer.new()
		top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_row.add_theme_constant_override(&"separation", 6)
		outer.add_child(top_row)

		var icon_rect := TextureRect.new()
		icon_rect.custom_minimum_size = Vector2(28, 28)
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_rect.texture = _build_skill_icon_texture(&"empty", Color(0.45, 0.44, 0.56, 1.0))
		top_row.add_child(icon_rect)

		var text_col := VBoxContainer.new()
		text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text_col.add_theme_constant_override(&"separation", 1)
		top_row.add_child(text_col)

		var hdr := HBoxContainer.new()
		hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hdr.add_theme_constant_override(&"separation", 4)
		text_col.add_child(hdr)

		var key_lbl := Label.new()
		key_lbl.text = "[%d]" % (i + 1)
		key_lbl.add_theme_font_size_override(&"font_size", 11)
		key_lbl.add_theme_color_override(&"font_color", Color(0.98, 0.86, 0.46, 1.0))
		hdr.add_child(key_lbl)

		var cd_lbl := Label.new()
		cd_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cd_lbl.text = "--"
		cd_lbl.add_theme_font_size_override(&"font_size", 10)
		cd_lbl.add_theme_color_override(&"font_color", Color(0.68, 0.66, 0.80, 0.85))
		hdr.add_child(cd_lbl)

		var name_lbl := Label.new()
		name_lbl.text = "Slot Kosong"
		name_lbl.clip_text = true
		name_lbl.add_theme_font_size_override(&"font_size", 10)
		name_lbl.add_theme_color_override(&"font_color", Color(0.74, 0.72, 0.84, 0.78))
		text_col.add_child(name_lbl)

		var cd_bar := ProgressBar.new()
		cd_bar.custom_minimum_size = Vector2(0, 6)
		cd_bar.show_percentage = false
		cd_bar.max_value = 100.0
		cd_bar.value = 0.0
		var bar_bg := StyleBoxFlat.new()
		bar_bg.bg_color = Color(0.05, 0.04, 0.09, 0.95)
		bar_bg.set_corner_radius_all(2)
		var bar_fill := StyleBoxFlat.new()
		bar_fill.bg_color = Color(0.42, 0.90, 1.0, 1.0)
		bar_fill.set_corner_radius_all(2)
		cd_bar.add_theme_stylebox_override(&"background", bar_bg)
		cd_bar.add_theme_stylebox_override(&"fill", bar_fill)
		outer.add_child(cd_bar)

		skill_bar_row.add_child(card)
		_skill_slot_widgets.append({
			"card": card,
			"style": style,
			"icon": icon_rect,
			"key": key_lbl,
			"name": name_lbl,
			"cd_lbl": cd_lbl,
			"cd_bar": cd_bar,
			"bar_fill": bar_fill,
			"accent": Color(0.42, 0.90, 1.0, 1.0),
			"empty": true,
		})


func _on_skills_changed(skill_slots: Array) -> void:
	if _skill_slot_widgets.is_empty():
		_setup_skill_bar_slots()
	for i in mini(skill_slots.size(), _skill_slot_widgets.size()):
		var entry: Dictionary = skill_slots[i] as Dictionary
		var w: Dictionary = _skill_slot_widgets[i]
		var is_empty: bool = bool(entry.get("empty", true))
		var is_disabled: bool = bool(entry.get("disabled", false))
		var accent: Color = entry.get("accent", Color(0.45, 0.44, 0.56, 1.0)) as Color
		var icon_kind: StringName = StringName(str(entry.get("icon_kind", "empty")))
		var is_temp: bool = bool(entry.get("is_temporary", false))
		w["empty"] = is_empty
		w["disabled"] = is_disabled
		w["accent"] = accent

		var style: StyleBoxFlat = w["style"] as StyleBoxFlat
		var fill: StyleBoxFlat = w["bar_fill"] as StyleBoxFlat
		var icon_rect: TextureRect = w["icon"] as TextureRect
		var name_lbl: Label = w["name"] as Label
		var cd_lbl: Label = w["cd_lbl"] as Label
		var cd_bar: ProgressBar = w["cd_bar"] as ProgressBar

		icon_rect.texture = _build_skill_icon_texture(icon_kind, accent.darkened(0.45) if is_disabled else accent)
		if is_empty:
			style.border_color = Color(0.32, 0.30, 0.42, 0.72)
			name_lbl.text = "Slot %d" % (i + 1)
			name_lbl.add_theme_font_size_override(&"font_size", 10)
			name_lbl.add_theme_color_override(&"font_color", Color(0.62, 0.60, 0.72, 0.70))
			cd_lbl.text = "--"
			cd_lbl.add_theme_color_override(&"font_color", Color(0.55, 0.54, 0.65, 0.65))
			cd_bar.value = 0.0
		elif is_disabled:
			style.border_color = Color(0.48, 0.36, 0.54, 0.78)
			var dis_msg: String = str(entry.get("disabled_label", "Belum tersedia untuk Grace"))
			name_lbl.text = dis_msg
			name_lbl.add_theme_font_size_override(&"font_size", 8)
			name_lbl.add_theme_color_override(&"font_color", Color(0.84, 0.72, 0.90, 0.92))
			cd_lbl.text = "KUNCI"
			cd_lbl.add_theme_color_override(&"font_color", Color(0.76, 0.58, 0.84, 0.88))
			cd_bar.value = 0.0
		else:
			style.border_color = Color(0.98, 0.78, 0.32, 0.92) if is_temp else accent
			fill.bg_color = accent
			var sk_name: String = str(entry.get("name", "Skill"))
			name_lbl.text = sk_name
			var fsz: int = 11 if sk_name.length() <= 14 else (9 if sk_name.length() <= 18 else 8)
			name_lbl.add_theme_font_size_override(&"font_size", fsz)
			name_lbl.add_theme_color_override(&"font_color", Color(0.98, 0.95, 0.86, 1.0) if is_temp else Color(0.94, 0.94, 1.0, 1.0))
			var rem: float = float(entry.get("remaining", 0.0))
			var tot: float = maxf(0.1, float(entry.get("cooldown", 1.0)))
			_apply_skill_slot_cd(w, rem, tot, false)


func _on_skill_cooldown_changed(slot_index: int, remaining: float, total: float, is_active: bool) -> void:
	if slot_index < 0 or slot_index >= _skill_slot_widgets.size():
		return
	var w: Dictionary = _skill_slot_widgets[slot_index]
	if bool(w.get("empty", true)) or bool(w.get("disabled", false)):
		return
	_apply_skill_slot_cd(w, remaining, total, is_active)


func _apply_skill_slot_cd(w: Dictionary, remaining: float, total: float, is_active: bool) -> void:
	var cd_lbl: Label = w["cd_lbl"] as Label
	var cd_bar: ProgressBar = w["cd_bar"] as ProgressBar
	var fill: StyleBoxFlat = w["bar_fill"] as StyleBoxFlat
	var accent: Color = w["accent"] as Color

	var safe_tot: float = maxf(0.1, total)
	if is_active:
		cd_lbl.text = "AKTIF"
		cd_lbl.add_theme_color_override(&"font_color", Color(1.0, 0.92, 0.48, 1.0))
		cd_bar.value = 100.0
		fill.bg_color = Color(1.0, 0.84, 0.36, 1.0)
	elif remaining > 0.02:
		cd_lbl.text = "%.1fs" % remaining
		cd_lbl.add_theme_color_override(&"font_color", Color(0.95, 0.62, 0.48, 1.0))
		cd_bar.value = clampf((1.0 - remaining / safe_tot) * 100.0, 0.0, 100.0)
		fill.bg_color = accent.darkened(0.35)
	else:
		cd_lbl.text = "SIAP"
		cd_lbl.add_theme_color_override(&"font_color", Color(0.56, 0.98, 0.78, 1.0))
		cd_bar.value = 100.0
		fill.bg_color = accent


func _build_skill_icon_texture(icon_kind: StringName, accent: Color) -> ImageTexture:
	var img := Image.create(14, 14, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.06, 0.05, 0.11, 0.95))
	var rim := accent.darkened(0.45)
	for i in 14:
		img.set_pixel(i, 0, rim)
		img.set_pixel(i, 13, rim)
		img.set_pixel(0, i, rim)
		img.set_pixel(13, i, rim)

	var hi := accent.lightened(0.35)
	match icon_kind:
		&"dash_slash":
			for k in 8:
				var x: int = 3 + k
				var y: int = 10 - k
				img.set_pixel(x, y, hi)
				if x + 1 < 13:
					img.set_pixel(x + 1, y, accent)
			img.set_pixel(3, 4, accent)
			img.set_pixel(4, 4, accent)
			img.set_pixel(2, 6, rim)
			img.set_pixel(3, 6, accent)
			img.set_pixel(4, 6, hi)
		&"whirl_360":
			var pts: Array[Vector2i] = [
				Vector2i(5, 3), Vector2i(6, 3), Vector2i(7, 3), Vector2i(8, 3),
				Vector2i(10, 5), Vector2i(10, 6), Vector2i(10, 7), Vector2i(10, 8),
				Vector2i(8, 10), Vector2i(7, 10), Vector2i(6, 10), Vector2i(5, 10),
				Vector2i(3, 8), Vector2i(3, 7), Vector2i(3, 6), Vector2i(3, 5),
			]
			for idx in pts.size():
				var p: Vector2i = pts[idx]
				img.set_pixel(p.x, p.y, hi if (idx % 4 < 2) else accent)
			img.set_pixel(6, 6, hi)
			img.set_pixel(7, 7, hi)
		&"parry":
			for y in range(3, 11):
				for x in range(4, 10):
					if x == 4 or x == 9 or y == 3 or y == 10:
						img.set_pixel(x, y, hi)
					else:
						img.set_pixel(x, y, accent.darkened(0.25))
		_:
			for k in range(5, 9):
				img.set_pixel(k, 6, rim)
				img.set_pixel(6, k, rim)
	return ImageTexture.create_from_image(img)
