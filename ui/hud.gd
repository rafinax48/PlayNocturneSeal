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
	GameManager.kill_count_changed.connect(_on_kill_count_changed)
	PlayerProgress.progress_changed.connect(_sync_potions)
	_setup_boss_hud()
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
