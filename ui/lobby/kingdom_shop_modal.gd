extends Control

signal closed()

@onready var title_label: Label = $Center/Panel/Margin/VBox/HeaderRow/TitleLabel
@onready var gold_label: Label = $Center/Panel/Margin/VBox/HeaderRow/GoldLabel
@onready var subtitle_label: Label = $Center/Panel/Margin/VBox/SubtitleLabel
@onready var items_list: VBoxContainer = $Center/Panel/Margin/VBox/Scroll/ItemsList
@onready var close_button: Button = $Center/Panel/Margin/VBox/CloseButton

var _mode: StringName = &"enhance"


func _ready() -> void:
	visible = false
	close_button.pressed.connect(_close)
	PlayerProgress.progress_changed.connect(_on_progress_changed)


func open_mode(mode: StringName) -> void:
	_mode = mode
	visible = true
	_rebuild()
	close_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"pause"):
		_close()
		get_viewport().set_input_as_handled()


func _on_progress_changed() -> void:
	if visible:
		_rebuild()


func _rebuild() -> void:
	gold_label.text = "Gold: %d G" % PlayerProgress.gold
	for child in items_list.get_children():
		child.queue_free()

	match _mode:
		&"enhance":
			title_label.text = "BLACKSMITH FORGE — TOKO ENHANCE"
			subtitle_label.text = "Tempa kekuatan permanen yang terbawa ke setiap Dungeon."
			_build_enhance_rows()
		&"weapons":
			title_label.text = "ROYAL ARMORY — TOKO SENJATA"
			subtitle_label.text = "Beli, jual (refund 60%), dan pasang senjata awal untuk berburu."
			_build_weapon_rows()
		&"potions":
			title_label.text = "ALCHEMIST APOTHECARY — TOKO RAMUAN"
			subtitle_label.text = "Ramuan dapat diminum saat bertempur di dungeon dengan tombol [Q] [E] [R]."
			_build_potion_rows()
		&"guild":
			title_label.text = "ADVENTURER'S GUILD — MISI & KARTU GUILD"
			subtitle_label.text = "Ambil misi sesuai level Kartu Guild untuk memperoleh upah Gold & Guild XP."
			_build_guild_rows()
		&"gate":
			title_label.text = "GERBANG UTARA — PILIH DUNGEON (LEVEL 1 - 10)"
			subtitle_label.text = "Naikkan level Kartu Guild di Guild Hall untuk membuka level dungeon lebih dalam."
			_build_gate_rows()


func _build_enhance_rows() -> void:
	var specs := [
		{"key": &"weapon", "name": "Tempa Senjata (Weapon Edge)", "bonus": "+12% Weapon Damage / Lv", "accent": Color(0.95, 0.34, 0.46, 1.0)},
		{"key": &"armor", "name": "Tempa Pelindung (Royal Ward)", "bonus": "+15 Max HP / Lv", "accent": Color(0.42, 0.84, 0.98, 1.0)},
		{"key": &"boots", "name": "Tempa Langkah (Swift Tabi)", "bonus": "+5% Move Speed & -4% Dash CD / Lv", "accent": Color(0.76, 0.44, 0.98, 1.0)},
	]
	for spec in specs:
		var k: StringName = spec["key"]
		var lvl := PlayerProgress.get_enhance_level(k)
		var maxed := lvl >= PlayerProgress.MAX_ENHANCE_LEVEL
		var cost := PlayerProgress.get_enhance_cost(k)
		var right_btn := Button.new()
		if maxed:
			right_btn.text = "MAX (Lv.%d)" % lvl
			right_btn.disabled = true
		else:
			right_btn.text = "Enhance (%d G)" % cost
			right_btn.disabled = PlayerProgress.gold < cost
			right_btn.pressed.connect(func() -> void:
				if PlayerProgress.upgrade_enhancement(k):
					AudioManager.play_sfx(&"coin", 0.05)
			)
		items_list.add_child(_make_row(
			"%s  [Lv.%d/%d]" % [spec["name"], lvl, PlayerProgress.MAX_ENHANCE_LEVEL],
			str(spec["bonus"]),
			spec["accent"] as Color,
			[right_btn]
		))


func _build_weapon_rows() -> void:
	for item in PlayerProgress.WEAPON_SHOP_CATALOG:
		var id: StringName = item["id"]
		var price := int(item["price"])
		var owned := PlayerProgress.is_weapon_owned(id)
		var equipped := PlayerProgress.equipped_weapon_id == id
		var buttons: Array[Button] = []

		if not owned:
			var buy_btn := Button.new()
			buy_btn.text = "Beli (%d G)" % price
			buy_btn.disabled = PlayerProgress.gold < price
			buy_btn.pressed.connect(func() -> void:
				if PlayerProgress.buy_weapon(id):
					AudioManager.play_sfx(&"coin", 0.05)
			)
			buttons.append(buy_btn)
		else:
			var eq_btn := Button.new()
			eq_btn.text = "Terpasang" if equipped else "Pasang"
			eq_btn.disabled = equipped
			eq_btn.pressed.connect(func() -> void:
				PlayerProgress.equip_weapon(id)
			)
			buttons.append(eq_btn)

			if PlayerProgress.owned_weapons.size() > 1 and price > 0:
				var refund := PlayerProgress.get_weapon_sell_price(id)
				var sell_btn := Button.new()
				sell_btn.text = "Jual (+%d G)" % refund
				sell_btn.pressed.connect(func() -> void:
					if PlayerProgress.sell_weapon(id):
						AudioManager.play_sfx(&"coin", 0.05)
				)
				buttons.append(sell_btn)

		var status_tag := " [TERPASANG]" if equipped else (" [DIMILIKI]" if owned else "")
		items_list.add_child(_make_row(
			str(item["name"]) + status_tag,
			str(item["description"]),
			Color(0.95, 0.72, 0.36, 1.0),
			buttons
		))


func _build_potion_rows() -> void:
	for item in PlayerProgress.POTION_CATALOG:
		var id: StringName = item["id"]
		var stock := PlayerProgress.get_potion_count(id)
		var cap := int(item["max_stack"])
		var price := int(item["price"])
		var buy_btn := Button.new()
		if stock >= cap:
			buy_btn.text = "Penuh (%d/%d)" % [stock, cap]
			buy_btn.disabled = true
		else:
			buy_btn.text = "Beli 1 (%d G)" % price
			buy_btn.disabled = PlayerProgress.gold < price
			buy_btn.pressed.connect(func() -> void:
				if PlayerProgress.buy_potion(id):
					AudioManager.play_sfx(&"coin", 0.05)
			)

		items_list.add_child(_make_row(
			"%s [%s]  —  Stok: %d / %d" % [item["name"], item["hotkey"], stock, cap],
			str(item["description"]),
			item["accent"] as Color,
			[buy_btn]
		))


func _build_guild_rows() -> void:
	var rank := PlayerProgress.get_guild_rank_info()
	var req := PlayerProgress.get_guild_xp_required(PlayerProgress.guild_level)
	var rank_col: Color = rank["color"]

	var xp_text := "MAX RANK" if PlayerProgress.guild_level >= PlayerProgress.MAX_GUILD_LEVEL else ("Guild XP: %d / %d" % [PlayerProgress.guild_xp, req])
	items_list.add_child(_make_row(
		"Kartu Guild: %s · Level %d / 10" % [rank["code"], PlayerProgress.guild_level],
		"%s  |  Akses Dungeon: Level 1 – %d" % [xp_text, PlayerProgress.max_unlocked_stage()],
		rank_col,
		[]
	))

	if not PlayerProgress.active_mission.is_empty():
		var m := PlayerProgress.active_mission
		var prog := int(m.get("progress", 0))
		var goal := int(m.get("goal", 1))
		var complete := prog >= goal
		var act_btn := Button.new()
		if complete:
			act_btn.text = "Klaim Upah (+%d G)" % int(m.get("reward_gold", 0))
			act_btn.pressed.connect(func() -> void:
				var res := PlayerProgress.claim_mission_reward()
				if not res.is_empty():
					AudioManager.play_sfx(&"level_up" if bool(res.get("ranked_up", false)) else &"coin", 0.0)
			)
		else:
			act_btn.text = "Berjalan (%d/%d)" % [prog, goal]
			act_btn.disabled = true

		items_list.add_child(_make_row(
			"MISI AKTIF: " + str(m.get("title", "")),
			"%s · Hadiah: %d Gold + %d Guild XP" % [m.get("description", ""), int(m.get("reward_gold", 0)), int(m.get("reward_xp", 0))],
			Color(0.42, 0.96, 0.62, 1.0) if complete else Color(0.98, 0.82, 0.38, 1.0),
			[act_btn]
		))

	var offers := PlayerProgress.get_missions_for_level(PlayerProgress.guild_level)
	for offer in offers:
		var take_btn := Button.new()
		take_btn.text = "Ambil Misi"
		take_btn.pressed.connect(func() -> void:
			PlayerProgress.accept_mission(offer)
		)
		items_list.add_child(_make_row(
			str(offer["title"]),
			"%s · Upah: %d Gold + %d Guild XP" % [offer["description"], int(offer["reward_gold"]), int(offer["reward_xp"])],
			Color(0.76, 0.5, 0.98, 1.0),
			[take_btn]
		))


func _build_gate_rows() -> void:
	var unlocked_max := PlayerProgress.max_unlocked_stage()
	for num in range(1, GameManager.TOTAL_STAGES + 1):
		var stg := GameManager.get_stage_data(num)
		if stg == null:
			continue
		var unlocked := num <= unlocked_max
		var btn := Button.new()
		if unlocked:
			btn.text = "Masuk Level %d" % num
			btn.pressed.connect(func() -> void:
				visible = false
				GameManager.start_stage(num)
			)
		else:
			btn.text = "Butuh Kartu Lv.%d" % num
			btn.disabled = true

		items_list.add_child(_make_row(
			"LEVEL %d · %s" % [stg.stage_number, stg.stage_name],
			"%s  |  ♪ %s  |  Durasi %ds" % [stg.subtitle, stg.bgm_title, int(stg.duration_seconds)],
			stg.accent_color if unlocked else Color(0.45, 0.42, 0.55, 0.8),
			[btn]
		))


func _make_row(title: String, desc: String, accent: Color, buttons: Array[Button]) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.07, 0.16, 0.92)
	style.border_color = Color(accent.r, accent.g, accent.b, 0.72)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override(&"panel", style)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override(&"separation", 14)
	panel.add_child(hbox)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override(&"separation", 3)
	hbox.add_child(text_col)

	var t_lbl := Label.new()
	t_lbl.text = title
	t_lbl.add_theme_font_size_override(&"font_size", 15)
	t_lbl.add_theme_color_override(&"font_color", accent)
	text_col.add_child(t_lbl)

	var d_lbl := Label.new()
	d_lbl.text = desc
	d_lbl.add_theme_font_size_override(&"font_size", 12)
	d_lbl.add_theme_color_override(&"font_color", Color(0.84, 0.82, 0.92, 0.94))
	d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_col.add_child(d_lbl)

	for b in buttons:
		b.custom_minimum_size = Vector2(138, 36)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hbox.add_child(b)

	return panel


func _close() -> void:
	visible = false
	closed.emit()
