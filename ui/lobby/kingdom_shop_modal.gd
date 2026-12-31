extends Control

signal closed()

const NocturneUI := preload("res://ui/nocturne_ui.gd")
const NocturneLoc := preload("res://ui/nocturne_loc.gd")

const WEAPON_LOCALIZED_COPY := {
	&"ofuda_barrage": {
		"name": "Ofuda Barrage",
		"en": "Consecrated temple talismans fired straight toward your manual aim.",
		"id": "Senapan segel kuil yang menembakkan jimat suci lurus ke arah bidikan.",
	},
	&"royal_sword": {
		"name": "Nocturne Greatsword",
		"en": "Silver knight's blade unleashing wide piercing golden waves.",
		"id": "Pedang baja perak ksatria malam — menebas luas dengan gelombang pedang emas menembus musuh.",
	},
	&"eclipse_slash": {
		"name": "Eclipse Slash",
		"en": "Obsidian-crimson crescent blade that cleaves shadows and inflicts Curse.",
		"id": "Bilah bulan sabit obsidian-merah yang menebas bayangan dan melukai musuh.",
	},
	&"spirit_lanterns": {
		"name": "Spirit Lanterns",
		"en": "Hitodama lantern ward orbiting you and searing nearby fiends.",
		"id": "Tongkat lentera arwah Hitodama yang melontarkan api roh biru membara.",
	},
	&"astral_grimoire": {
		"name": "Astral Grimoire",
		"en": "Gilded ancient tome firing rapid volleys of violet-gold star bolts.",
		"id": "Buku sihir kuno berjilid emas — memanggil rentetan peluru bintang ungu-emas cepat.",
	},
	&"katana_iaido": {
		"name": "Moonshadow Iaido",
		"en": "Swift silver moon katana — unlocks active skill [1] Iai Flash Draw.",
		"id": "Katana bulan perak berteknik hunus cepat — membuka skill [1] Iai Flash Draw.",
	},
}

const POTION_DESC_ID := {
	&"health": "Memulihkan 55 HP seketika di dalam dungeon.",
	&"fury": "+40% Weapon Damage selama 14 detik di dalam dungeon.",
	&"ward": "+35% Kecepatan & 2.5 detik kebal di dalam dungeon.",
}

const COMPLETE_COLOR := Color("#A8D4AD")

var _mode: StringName = &"enhance"
var _selected_stage: int = 1
var _panel: PanelContainer
var _title_label: Label
var _treasury_prefix_label: Label
var _gold_label: Label
var _subtitle_label: Label
var _body_box: VBoxContainer
var _footer_status_label: Label
var _close_button: Button
var _enter_stage_button: Button
var _gate_tiles: Dictionary = {}
var _focus_targets: Array[Control] = []
var _rebuild_queued: bool = false


func _ready() -> void:
	theme = NocturneUI.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_shell()
	PlayerProgress.progress_changed.connect(_on_progress_changed)
	EventBus.language_changed.connect(_on_language_changed)


func _on_language_changed(_locale: String) -> void:
	if _treasury_prefix_label != null:
		_treasury_prefix_label.text = NocturneLoc.t("shop_treasury")
	if _close_button != null:
		_close_button.text = NocturneLoc.t("close_esc")
	if visible:
		_rebuild(false)


func _build_shell() -> void:
	for ch in get_children():
		ch.queue_free()

	var scrim := ColorRect.new()
	scrim.color = NocturneUI.SCRIM
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(scrim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	# Zero content margins so corner brackets sit flush with the modal's outer frame
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(820, 0)
	_panel.add_theme_stylebox_override(&"panel", NocturneUI.make_vellum_style(NocturneUI.BG_VELLUM, NocturneUI.BRASS_BORDER, 0, 0))
	center.add_child(_panel)
	NocturneUI.attach_corner_brackets(_panel, NocturneUI.BRASS, 16.0, 8.0, 1.4, true)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override(&"margin_left", 34)
	margin.add_theme_constant_override(&"margin_top", 24)
	margin.add_theme_constant_override(&"margin_right", 34)
	margin.add_theme_constant_override(&"margin_bottom", 24)
	_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 12)
	margin.add_child(vbox)

	# Header
	var header_box := VBoxContainer.new()
	header_box.add_theme_constant_override(&"separation", 4)
	vbox.add_child(header_box)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override(&"separation", 16)
	header_box.add_child(header_row)

	_title_label = Label.new()
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.text = "ROYAL LEDGER"
	NocturneUI.apply_font(_title_label, NocturneUI.font_display(), 20, NocturneUI.BRASS_BRIGHT)
	header_row.add_child(_title_label)

	var treasury_box := HBoxContainer.new()
	treasury_box.add_theme_constant_override(&"separation", 8)
	treasury_box.alignment = BoxContainer.ALIGNMENT_END
	header_row.add_child(treasury_box)

	_treasury_prefix_label = Label.new()
	_treasury_prefix_label.text = NocturneLoc.t("shop_treasury")
	_treasury_prefix_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	NocturneUI.apply_font(_treasury_prefix_label, NocturneUI.font_mono(), 10, NocturneUI.BONE_DIM)
	treasury_box.add_child(_treasury_prefix_label)

	_gold_label = Label.new()
	_gold_label.text = "150 Gold"
	_gold_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	NocturneUI.apply_font(_gold_label, NocturneUI.font_mono(), 14, NocturneUI.BRASS_BRIGHT)
	treasury_box.add_child(_gold_label)

	_subtitle_label = Label.new()
	_subtitle_label.text = "..."
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	NocturneUI.apply_font(_subtitle_label, NocturneUI.font_body(), 12, NocturneUI.BONE_MUTED)
	header_box.add_child(_subtitle_label)

	vbox.add_child(NocturneUI.make_hairline())

	# Dynamic Body (no scrolling chrome for any of the 5 modes)
	_body_box = VBoxContainer.new()
	_body_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_box.add_theme_constant_override(&"separation", 0)
	vbox.add_child(_body_box)

	vbox.add_child(NocturneUI.make_hairline())

	# Footer
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override(&"separation", 16)
	vbox.add_child(footer)

	_close_button = Button.new()
	_close_button.text = NocturneLoc.t("close_esc")
	_close_button.custom_minimum_size = Vector2(150, 38)
	_close_button.set_meta(&"focus_key", "close")
	NocturneUI.style_quiet_button(_close_button, 18, 8, 12)
	_close_button.pressed.connect(_close)
	footer.add_child(_close_button)

	_footer_status_label = Label.new()
	_footer_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_footer_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	NocturneUI.apply_font(_footer_status_label, NocturneUI.font_mono(), 11, NocturneUI.BONE_MUTED)
	footer.add_child(_footer_status_label)

	_enter_stage_button = Button.new()
	_enter_stage_button.text = "ENTER LEVEL 1"
	_enter_stage_button.custom_minimum_size = Vector2(190, 38)
	_enter_stage_button.set_meta(&"focus_key", "enter_stage")
	_enter_stage_button.visible = false
	NocturneUI.style_primary_brass_button(_enter_stage_button, 22, 8, 12)
	_enter_stage_button.pressed.connect(func() -> void: _enter_stage(_selected_stage))
	footer.add_child(_enter_stage_button)


func open_mode(mode: StringName) -> void:
	_mode = mode
	if _mode == &"gate":
		var max_open: int = PlayerProgress.max_unlocked_stage()
		_selected_stage = clampi(GameManager.current_stage_number, 1, maxi(1, max_open))
	visible = true
	_rebuild(true)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"pause"):
		_close()
		get_viewport().set_input_as_handled()


func _on_progress_changed() -> void:
	if not visible or _rebuild_queued:
		return
	_rebuild_queued = true
	call_deferred(&"_flush_rebuild")


func _flush_rebuild() -> void:
	_rebuild_queued = false
	if visible:
		_rebuild(false)


func _rebuild(is_initial_open: bool = false) -> void:
	var saved_key := ""
	var saved_row_key := ""
	var saved_idx := -1
	if not is_initial_open and is_inside_tree():
		var owner_ctrl := get_viewport().gui_get_focus_owner()
		if owner_ctrl != null and is_ancestor_of(owner_ctrl):
			saved_key = str(owner_ctrl.get_meta(&"focus_key", ""))
			saved_row_key = str(owner_ctrl.get_meta(&"row_key", ""))
			saved_idx = _focus_targets.find(owner_ctrl)

	_treasury_prefix_label.text = NocturneLoc.t("shop_treasury")
	_close_button.text = NocturneLoc.t("close_esc")
	_gold_label.text = NocturneLoc.tf("gold_suffix", [PlayerProgress.gold])
	_focus_targets.clear()
	_gate_tiles.clear()
	for child in _body_box.get_children():
		child.queue_free()

	_enter_stage_button.visible = (_mode == &"gate")
	_footer_status_label.text = ""

	match _mode:
		&"enhance":
			_panel.custom_minimum_size = Vector2(820, 0)
			_title_label.text = NocturneLoc.t("shop_enhance_title")
			_subtitle_label.text = NocturneLoc.t("shop_enhance_sub")
			_build_enhance_rows()
		&"weapons":
			_panel.custom_minimum_size = Vector2(880, 0)
			_title_label.text = NocturneLoc.t("shop_weapons_title")
			_subtitle_label.text = NocturneLoc.t("shop_weapons_sub")
			_build_weapon_rows()
		&"potions":
			_panel.custom_minimum_size = Vector2(820, 0)
			_title_label.text = NocturneLoc.t("shop_potions_title")
			_subtitle_label.text = NocturneLoc.t("shop_potions_sub")
			_build_potion_rows()
		&"guild":
			_panel.custom_minimum_size = Vector2(840, 0)
			_title_label.text = NocturneLoc.t("shop_guild_title")
			_subtitle_label.text = NocturneLoc.t("shop_guild_sub")
			_build_guild_rows()
		&"gate":
			_panel.custom_minimum_size = Vector2(980, 0)
			_title_label.text = NocturneLoc.t("shop_gate_title")
			_subtitle_label.text = NocturneLoc.t("shop_gate_sub")
			_build_gate_grid()

	_restore_focus(is_initial_open, saved_key, saved_row_key, saved_idx)


func _restore_focus(is_initial_open: bool, saved_key: String, saved_row_key: String, saved_idx: int) -> void:
	if not is_initial_open:
		if saved_key == "close":
			_close_button.grab_focus()
			return
		if saved_key == "enter_stage" and _enter_stage_button.visible and not _enter_stage_button.disabled:
			_enter_stage_button.grab_focus()
			return
		if saved_key != "":
			for ctrl in _focus_targets:
				if str(ctrl.get_meta(&"focus_key", "")) == saved_key and _is_focusable_enabled(ctrl):
					ctrl.grab_focus()
					return
		if saved_row_key != "":
			for ctrl in _focus_targets:
				if str(ctrl.get_meta(&"row_key", "")) == saved_row_key and _is_focusable_enabled(ctrl):
					ctrl.grab_focus()
					return
		if saved_idx >= 0 and not _focus_targets.is_empty():
			var clamped_idx := clampi(saved_idx, 0, _focus_targets.size() - 1)
			for offset in _focus_targets.size():
				var candidate := _focus_targets[(clamped_idx + offset) % _focus_targets.size()]
				if _is_focusable_enabled(candidate):
					candidate.grab_focus()
					return

	for ctrl in _focus_targets:
		if _is_focusable_enabled(ctrl):
			ctrl.grab_focus()
			return
	if _enter_stage_button.visible and not _enter_stage_button.disabled:
		_enter_stage_button.grab_focus()
	else:
		_close_button.grab_focus()


func _is_focusable_enabled(ctrl: Control) -> bool:
	if ctrl == null or not is_instance_valid(ctrl) or not ctrl.visible:
		return false
	if ctrl is BaseButton:
		return not (ctrl as BaseButton).disabled
	return true


func _build_enhance_rows() -> void:
	var is_id: bool = NocturneLoc.is_indonesian()
	var specs: Array[Dictionary] = [
		{
			"key": &"weapon",
			"name": "Tempa Senjata (Weapon Edge)" if is_id else "Weapon Edge",
			"bonus": "+12% Damage Senjata per level." if is_id else "+12% Weapon Damage per level.",
		},
		{
			"key": &"armor",
			"name": "Tempa Pelindung (Royal Ward)" if is_id else "Royal Ward",
			"bonus": "+15 Max HP per level." if is_id else "+15 Max HP per level.",
		},
		{
			"key": &"boots",
			"name": "Tempa Langkah (Swift Tabi)" if is_id else "Swift Tabi",
			"bonus": "+5% Kecepatan Gerak dan -4% Cooldown Dash per level." if is_id else "+5% Move Speed and -4% Dash Cooldown per level.",
		},
	]
	for i in specs.size():
		var spec: Dictionary = specs[i]
		var k: StringName = spec["key"] as StringName
		var lvl: int = PlayerProgress.get_enhance_level(k)
		var maxed: bool = lvl >= PlayerProgress.MAX_ENHANCE_LEVEL
		var cost: int = PlayerProgress.get_enhance_cost(k)
		var row_key := "enhance:%s" % String(k)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(154, 34)
		btn.set_meta(&"focus_key", row_key)
		btn.set_meta(&"row_key", row_key)
		if maxed:
			btn.text = "MAX · Lv.%d" % lvl
			btn.disabled = true
			NocturneUI.style_quiet_button(btn, 14, 7, 11)
		elif PlayerProgress.gold >= cost:
			btn.text = ("Tempa · %d G" if is_id else "Enhance · %d G") % cost
			NocturneUI.style_primary_brass_button(btn, 14, 7, 11)
			btn.pressed.connect(func() -> void:
				if PlayerProgress.upgrade_enhancement(k):
					AudioManager.play_sfx(&"coin", 0.05)
			)
		else:
			btn.text = "%d G" % cost
			btn.disabled = true
			NocturneUI.style_quiet_button(btn, 14, 7, 11)
		_focus_targets.append(btn)

		var level_tag := "Lv.%d / %d" % [lvl, PlayerProgress.MAX_ENHANCE_LEVEL]
		_body_box.add_child(_make_ledger_row(
			str(spec["name"]),
			level_tag,
			NocturneUI.BRASS if maxed else NocturneUI.BONE_MUTED,
			str(spec["bonus"]),
			null,
			[btn],
			66,
			i < specs.size() - 1
		))


func _build_weapon_rows() -> void:
	var is_id: bool = NocturneLoc.is_indonesian()
	var catalog: Array = PlayerProgress.WEAPON_SHOP_CATALOG
	for i in catalog.size():
		var item: Dictionary = catalog[i] as Dictionary
		var id: StringName = item["id"] as StringName
		var price: int = int(item["price"])
		var owned: bool = PlayerProgress.is_weapon_owned(id)
		var equipped: bool = PlayerProgress.equipped_weapon_id == id
		var row_key := "weapon:%s" % String(id)

		var display_name := str(item.get("name", String(id)))
		var desc_text := str(item.get("description", ""))
		if WEAPON_LOCALIZED_COPY.has(id):
			var loc_copy: Dictionary = WEAPON_LOCALIZED_COPY[id] as Dictionary
			display_name = str(loc_copy["name"])
			desc_text = str(loc_copy["id"] if is_id else loc_copy["en"])

		var buttons: Array[Button] = []
		if not owned:
			var buy_btn := Button.new()
			buy_btn.custom_minimum_size = Vector2(132, 32)
			buy_btn.set_meta(&"focus_key", row_key + ":buy")
			buy_btn.set_meta(&"row_key", row_key)
			if PlayerProgress.gold >= price:
				buy_btn.text = NocturneLoc.tf("shop_buy", [price])
				NocturneUI.style_primary_brass_button(buy_btn, 12, 6, 11)
				buy_btn.pressed.connect(func() -> void:
					if PlayerProgress.buy_weapon(id):
						AudioManager.play_sfx(&"coin", 0.05)
				)
			else:
				buy_btn.text = "%d G" % price
				buy_btn.disabled = true
				NocturneUI.style_quiet_button(buy_btn, 12, 6, 11)
			buttons.append(buy_btn)
			_focus_targets.append(buy_btn)
		else:
			var eq_btn := Button.new()
			eq_btn.custom_minimum_size = Vector2(106, 32)
			eq_btn.set_meta(&"focus_key", row_key + ":equip")
			eq_btn.set_meta(&"row_key", row_key)
			if equipped:
				eq_btn.text = NocturneLoc.t("shop_equipped")
				eq_btn.disabled = true
				NocturneUI.style_quiet_button(eq_btn, 12, 6, 11)
				eq_btn.add_theme_stylebox_override(&"disabled", NocturneUI.make_flat_style(Color(0.11, 0.095, 0.14, 0.72), NocturneUI.BRASS_MUTED, 1, 1, 12, 6))
				eq_btn.add_theme_color_override(&"font_disabled_color", NocturneUI.BRASS)
			else:
				eq_btn.text = NocturneLoc.t("shop_equip")
				NocturneUI.style_quiet_button(eq_btn, 12, 6, 11)
				eq_btn.pressed.connect(func() -> void:
					PlayerProgress.equip_weapon(id)
				)
			buttons.append(eq_btn)
			_focus_targets.append(eq_btn)

			if PlayerProgress.owned_weapons.size() > 1 and price > 0:
				var refund: int = PlayerProgress.get_weapon_sell_price(id)
				var sell_btn := Button.new()
				sell_btn.custom_minimum_size = Vector2(120, 32)
				sell_btn.text = NocturneLoc.tf("shop_sell", [refund])
				sell_btn.set_meta(&"focus_key", row_key + ":sell")
				sell_btn.set_meta(&"row_key", row_key)
				NocturneUI.style_quiet_button(sell_btn, 10, 6, 11)
				sell_btn.pressed.connect(func() -> void:
					if PlayerProgress.sell_weapon(id):
						AudioManager.play_sfx(&"coin", 0.05)
				)
				buttons.append(sell_btn)
				_focus_targets.append(sell_btn)

		var owned_tag := "DIMILIKI" if is_id else "OWNED"
		var tag_text := NocturneLoc.t("shop_equipped") if equipped else (owned_tag if owned else "")
		var tag_color := NocturneUI.BRASS if equipped else NocturneUI.BONE_DIM
		var row_node := _make_ledger_row(
			display_name,
			tag_text,
			tag_color,
			desc_text,
			null,
			buttons,
			56,
			i < catalog.size() - 1
		)
		_body_box.add_child(row_node)


func _build_potion_rows() -> void:
	var is_id: bool = NocturneLoc.is_indonesian()
	var catalog: Array = PlayerProgress.POTION_CATALOG
	for i in catalog.size():
		var item: Dictionary = catalog[i] as Dictionary
		var id: StringName = item["id"] as StringName
		var stock: int = PlayerProgress.get_potion_count(id)
		var cap: int = int(item["max_stack"])
		var price: int = int(item["price"])
		var hotkey := str(item.get("hotkey", ""))
		var row_key := "potion:%s" % String(id)

		var buy_btn := Button.new()
		buy_btn.custom_minimum_size = Vector2(146, 34)
		buy_btn.set_meta(&"focus_key", row_key)
		buy_btn.set_meta(&"row_key", row_key)
		if stock >= cap:
			buy_btn.text = ("PENUH · %d/%d" if is_id else "FULL · %d/%d") % [stock, cap]
			buy_btn.disabled = true
			NocturneUI.style_quiet_button(buy_btn, 14, 7, 11)
		elif PlayerProgress.gold >= price:
			buy_btn.text = NocturneLoc.tf("shop_buy", [price])
			NocturneUI.style_primary_brass_button(buy_btn, 14, 7, 11)
			buy_btn.pressed.connect(func() -> void:
				if PlayerProgress.buy_potion(id):
					AudioManager.play_sfx(&"coin", 0.05)
			)
		else:
			buy_btn.text = "%d G" % price
			buy_btn.disabled = true
			NocturneUI.style_quiet_button(buy_btn, 14, 7, 11)
		_focus_targets.append(buy_btn)

		var keycap := NocturneUI.make_keycap(hotkey, 11, stock > 0)
		keycap.custom_minimum_size = Vector2(30, 30)
		keycap.size_flags_vertical = Control.SIZE_SHRINK_CENTER

		var desc_text := str(POTION_DESC_ID.get(id, item.get("description", ""))) if is_id else str(item.get("description", ""))
		_body_box.add_child(_make_ledger_row(
			str(item.get("name", String(id))),
			("Stok %d / %d" if is_id else "Stock %d / %d") % [stock, cap],
			NocturneUI.BRASS if stock > 0 else NocturneUI.BONE_DIM,
			desc_text,
			keycap,
			[buy_btn],
			66,
			i < catalog.size() - 1
		))


func _build_guild_rows() -> void:
	var is_id: bool = NocturneLoc.is_indonesian()
	var rank: Dictionary = PlayerProgress.get_guild_rank_info()
	var lvl: int = PlayerProgress.guild_level
	var max_lvl: int = PlayerProgress.MAX_GUILD_LEVEL
	var req: int = PlayerProgress.get_guild_xp_required(lvl)
	var rank_col: Color = (rank.get("color", NocturneUI.BRASS_BRIGHT) as Color).lightened(0.14)

	# Rank status ledger band
	var status_row := HBoxContainer.new()
	status_row.custom_minimum_size = Vector2(0, 56)
	status_row.add_theme_constant_override(&"separation", 20)
	_body_box.add_child(status_row)

	var rank_col_box := VBoxContainer.new()
	rank_col_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rank_col_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rank_col_box.add_theme_constant_override(&"separation", 3)
	status_row.add_child(rank_col_box)

	var rank_title := Label.new()
	rank_title.text = "%s · %s" % [str(rank.get("code", "F-Rank")), str(rank.get("title", "Iron Initiate"))]
	NocturneUI.apply_font(rank_title, NocturneUI.font_display(), 16, rank_col)
	rank_col_box.add_child(rank_title)

	var access_lbl := Label.new()
	var access_txt := ("AKSES ALAM: LV.1–%d" if is_id else "REALM ACCESS: LV.1–%d") % PlayerProgress.max_unlocked_stage()
	access_lbl.text = "%s   ·   %s" % [NocturneLoc.tf("gc_level", [lvl, max_lvl]), access_txt]
	NocturneUI.apply_font(access_lbl, NocturneUI.font_mono(), 10, NocturneUI.BONE_MUTED)
	rank_col_box.add_child(access_lbl)

	var xp_wrap := VBoxContainer.new()
	xp_wrap.custom_minimum_size = Vector2(210, 0)
	xp_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	xp_wrap.add_theme_constant_override(&"separation", 5)
	status_row.add_child(xp_wrap)

	var xp_bar := ProgressBar.new()
	xp_bar.custom_minimum_size = Vector2(210, 6)
	xp_bar.show_percentage = false
	xp_bar.max_value = 1 if lvl >= max_lvl else req
	xp_bar.value = 1 if lvl >= max_lvl else PlayerProgress.guild_xp
	xp_bar.add_theme_stylebox_override(&"background", NocturneUI.make_flat_style(Color(0.05, 0.045, 0.075, 0.96), NocturneUI.BRASS_HAIRLINE, 1, 0, 0, 0))
	xp_bar.add_theme_stylebox_override(&"fill", NocturneUI.make_flat_style(NocturneUI.BRASS, Color.TRANSPARENT, 0, 0, 0, 0))
	xp_wrap.add_child(xp_bar)

	var xp_lbl := Label.new()
	xp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	xp_lbl.text = NocturneLoc.t("gc_max_rank") if lvl >= max_lvl else ("Guild XP: %d / %d" % [PlayerProgress.guild_xp, req])
	NocturneUI.apply_font(xp_lbl, NocturneUI.font_mono(), 10, NocturneUI.BONE_MUTED)
	xp_wrap.add_child(xp_lbl)

	_body_box.add_child(NocturneUI.make_hairline())

	# Active Contract (if any)
	var has_active: bool = not PlayerProgress.active_mission.is_empty()
	if has_active:
		var m: Dictionary = PlayerProgress.active_mission
		var prog: int = int(m.get("progress", 0))
		var goal: int = int(m.get("goal", 1))
		var complete: bool = prog >= goal
		var act_btn := Button.new()
		act_btn.custom_minimum_size = Vector2(168, 34)
		act_btn.set_meta(&"focus_key", "guild:active")
		act_btn.set_meta(&"row_key", "guild:active")
		if complete:
			act_btn.text = ("Klaim · +%d G" if is_id else "Claim · +%d G") % int(m.get("reward_gold", 0))
			NocturneUI.style_primary_brass_button(act_btn, 14, 7, 11)
			act_btn.pressed.connect(func() -> void:
				var res: Dictionary = PlayerProgress.claim_mission_reward()
				if not res.is_empty():
					AudioManager.play_sfx(&"level_up" if bool(res.get("ranked_up", false)) else &"coin", 0.0)
			)
		else:
			act_btn.text = ("Progres %d / %d" if is_id else "Progress %d / %d") % [prog, goal]
			act_btn.disabled = true
			NocturneUI.style_quiet_button(act_btn, 14, 7, 11)
		_focus_targets.append(act_btn)

		var active_reward_lbl := "Hadiah" if is_id else "Reward"
		var active_desc := "%s  ·  %s: %d Gold + %d Guild XP" % [
			str(m.get("description", "")),
			active_reward_lbl,
			int(m.get("reward_gold", 0)),
			int(m.get("reward_xp", 0)),
		]
		var active_tag := ("SELESAI" if is_id else "COMPLETE") if complete else ("MISI AKTIF" if is_id else "ACTIVE CONTRACT")
		_body_box.add_child(_make_ledger_row(
			str(m.get("title", "Active Contract")),
			active_tag,
			COMPLETE_COLOR if complete else NocturneUI.BRASS_BRIGHT,
			active_desc,
			null,
			[act_btn],
			66,
			true
		))

	# Section header for offers
	var offers_hdr_pad := MarginContainer.new()
	offers_hdr_pad.add_theme_constant_override(&"margin_top", 10)
	offers_hdr_pad.add_theme_constant_override(&"margin_bottom", 4)
	_body_box.add_child(offers_hdr_pad)

	var offers_hdr := Label.new()
	offers_hdr.text = "KONTRAK TERSEDIA" if is_id else "AVAILABLE CONTRACTS"
	NocturneUI.apply_font(offers_hdr, NocturneUI.font_mono(), 10, NocturneUI.BONE_DIM)
	offers_hdr_pad.add_child(offers_hdr)

	_body_box.add_child(NocturneUI.make_hairline())

	var offers: Array[Dictionary] = PlayerProgress.get_missions_for_level(lvl)
	var reward_lbl := "Hadiah" if is_id else "Reward"
	for i in offers.size():
		var offer: Dictionary = offers[i]
		var offer_id := str(offer.get("id", "offer_%d" % i))
		var row_key := "guild:offer:%s" % offer_id
		var take_btn := Button.new()
		take_btn.custom_minimum_size = Vector2(158, 34)
		take_btn.text = "Ambil Kontrak" if is_id else "Accept Contract"
		take_btn.set_meta(&"focus_key", row_key)
		take_btn.set_meta(&"row_key", row_key)
		if not has_active:
			NocturneUI.style_primary_brass_button(take_btn, 14, 7, 11)
		else:
			NocturneUI.style_quiet_button(take_btn, 14, 7, 11)
		take_btn.pressed.connect(func() -> void:
			PlayerProgress.accept_mission(offer)
		)
		_focus_targets.append(take_btn)

		var offer_desc := "%s  ·  %s: %d Gold + %d Guild XP" % [
			str(offer.get("description", "")),
			reward_lbl,
			int(offer.get("reward_gold", 0)),
			int(offer.get("reward_xp", 0)),
		]
		_body_box.add_child(_make_ledger_row(
			str(offer.get("title", "Sealed Contract")),
			"LV.%d" % int(offer.get("target_stage", lvl)),
			NocturneUI.BRASS_MUTED,
			offer_desc,
			null,
			[take_btn],
			64,
			i < offers.size() - 1
		))


func _build_gate_grid() -> void:
	var unlocked_max: int = PlayerProgress.max_unlocked_stage()
	_selected_stage = clampi(_selected_stage, 1, maxi(1, unlocked_max))

	var grid_pad := MarginContainer.new()
	grid_pad.add_theme_constant_override(&"margin_top", 4)
	grid_pad.add_theme_constant_override(&"margin_bottom", 4)
	_body_box.add_child(grid_pad)

	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override(&"h_separation", 12)
	grid.add_theme_constant_override(&"v_separation", 12)
	grid_pad.add_child(grid)

	for num in range(1, GameManager.TOTAL_STAGES + 1):
		var stg: StageData = GameManager.get_stage_data(num)
		if stg == null:
			continue
		var unlocked: bool = num <= unlocked_max
		var tile := _make_gate_tile(stg, unlocked)
		grid.add_child(tile)
		_gate_tiles[num] = tile
		if unlocked:
			_focus_targets.append(tile)

	_update_gate_selection_visuals()


func _make_gate_tile(stg: StageData, unlocked: bool) -> Button:
	var num: int = stg.stage_number
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(172, 148)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.disabled = not unlocked
	btn.focus_mode = Control.FOCUS_ALL if unlocked else Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if unlocked else Control.CURSOR_ARROW
	btn.set_meta(&"focus_key", "gate:%d" % num)
	btn.set_meta(&"row_key", "gate:%d" % num)

	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override(&"margin_left", 12)
	pad.add_theme_constant_override(&"margin_top", 10)
	pad.add_theme_constant_override(&"margin_right", 12)
	pad.add_theme_constant_override(&"margin_bottom", 10)
	btn.add_child(pad)

	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override(&"separation", 5)
	pad.add_child(col)

	# Top meta row
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top)

	var num_lbl := Label.new()
	num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	num_lbl.text = "LV.%02d" % num
	NocturneUI.apply_font(num_lbl, NocturneUI.font_mono(), 12, NocturneUI.BRASS_BRIGHT if unlocked else NocturneUI.BONE_DIM)
	top.add_child(num_lbl)

	var top_sp := Control.new()
	top_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(top_sp)

	if unlocked:
		var status_lbl := Label.new()
		status_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		status_lbl.text = NocturneLoc.t("shop_unlocked")
		NocturneUI.apply_font(status_lbl, NocturneUI.font_mono(), 9, NocturneUI.BRASS)
		top.add_child(status_lbl)
	else:
		var lock_box := HBoxContainer.new()
		lock_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock_box.add_theme_constant_override(&"separation", 4)
		top.add_child(lock_box)

		var glyph := _LockGlyph.new()
		glyph.custom_minimum_size = Vector2(10, 12)
		glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		glyph.glyph_color = NocturneUI.BONE_DIM
		lock_box.add_child(glyph)

		var lock_lbl := Label.new()
		lock_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock_lbl.text = NocturneLoc.t("shop_locked")
		NocturneUI.apply_font(lock_lbl, NocturneUI.font_mono(), 9, NocturneUI.BONE_DIM)
		lock_box.add_child(lock_lbl)

	col.add_child(NocturneUI.make_hairline(NocturneUI.BRASS_HAIRLINE if unlocked else Color(0.32, 0.29, 0.34, 0.25)))

	# Stage Title
	var name_lbl := Label.new()
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_lbl.text = stg.stage_name
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	NocturneUI.apply_font(name_lbl, NocturneUI.font_display(), 12, NocturneUI.BONE if unlocked else NocturneUI.BONE_DIM)
	col.add_child(name_lbl)

	# Duration & BGM micro-info
	var meta_lbl := Label.new()
	meta_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meta_lbl.text = "%ds · %s" % [int(stg.duration_seconds), stg.bgm_title]
	meta_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	NocturneUI.apply_font(meta_lbl, NocturneUI.font_mono(), 9, NocturneUI.BONE_MUTED if unlocked else Color(0.45, 0.41, 0.38, 0.72))
	col.add_child(meta_lbl)

	col.add_child(NocturneUI.make_hairline(NocturneUI.BRASS_HAIRLINE if unlocked else Color(0.32, 0.29, 0.34, 0.25)))

	# Bottom indicator
	var footer_lbl := Label.new()
	footer_lbl.name = "TileActionLabel"
	footer_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if unlocked:
		footer_lbl.text = NocturneLoc.t("shop_enter_realm")
		NocturneUI.apply_font(footer_lbl, NocturneUI.font_display(), 10, NocturneUI.BRASS)
	else:
		footer_lbl.text = NocturneLoc.tf("shop_req_lv", [num])
		NocturneUI.apply_font(footer_lbl, NocturneUI.font_mono(), 10, NocturneUI.BONE_DIM)
	col.add_child(footer_lbl)

	if unlocked:
		btn.pressed.connect(func() -> void:
			if _selected_stage == num:
				_enter_stage(num)
			else:
				_selected_stage = num
				_update_gate_selection_visuals()
		)
		btn.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton:
				var mb := ev as InputEventMouseButton
				if mb.pressed and mb.double_click and mb.button_index == MOUSE_BUTTON_LEFT:
					_enter_stage(num)
		)
	return btn


func _update_gate_selection_visuals() -> void:
	var unlocked_max: int = PlayerProgress.max_unlocked_stage()
	var selected_stg: StageData = GameManager.get_stage_data(_selected_stage)

	for num_var in _gate_tiles.keys():
		var num: int = int(num_var)
		var btn: Button = _gate_tiles[num_var] as Button
		var unlocked: bool = num <= unlocked_max
		var selected: bool = (num == _selected_stage)

		if not unlocked:
			var lock_s := NocturneUI.make_flat_style(Color(0.06, 0.054, 0.082, 0.68), Color(0.32, 0.29, 0.34, 0.32), 1, 0, 0, 0)
			btn.add_theme_stylebox_override(&"disabled", lock_s)
			continue

		var normal_bg := Color(0.155, 0.128, 0.19, 0.98) if selected else Color(0.105, 0.09, 0.138, 0.92)
		var normal_border := NocturneUI.BRASS_BRIGHT if selected else Color(0.788, 0.651, 0.420, 0.48)
		var bw := 2 if selected else 1
		var n_s := NocturneUI.make_flat_style(normal_bg, normal_border, bw, 0, 0, 0)
		var h_s := NocturneUI.make_flat_style(Color(0.18, 0.148, 0.22, 0.98), Color("#F5DCA9"), 2 if selected else 1, 0, 0, 0)
		var p_s := NocturneUI.make_flat_style(Color(0.22, 0.18, 0.26, 0.99), NocturneUI.BRASS_BRIGHT, 2, 0, 0, 0)
		var f_s := NocturneUI.make_flat_style(Color(0.17, 0.14, 0.21, 0.98), Color("#F5DCA9"), 2, 0, 0, 0)
		btn.add_theme_stylebox_override(&"normal", n_s)
		btn.add_theme_stylebox_override(&"hover", h_s)
		btn.add_theme_stylebox_override(&"pressed", p_s)
		btn.add_theme_stylebox_override(&"focus", f_s)

		var action_lbl := btn.find_child("TileActionLabel", true, false) as Label
		if action_lbl != null:
			var enter_txt := NocturneLoc.t("shop_enter_realm")
			action_lbl.text = ("◆ " + enter_txt) if selected else enter_txt
			action_lbl.add_theme_color_override(&"font_color", NocturneUI.BRASS_BRIGHT if selected else NocturneUI.BRASS)

	if selected_stg != null:
		_enter_stage_button.text = NocturneLoc.tf("mm_enter_level", [_selected_stage])
		_enter_stage_button.disabled = _selected_stage > unlocked_max
		var sel_fmt := "Dipilih: Level %d · %s  —  Klik lagi atau tekan Enter" if NocturneLoc.is_indonesian() else "Selected: Level %d · %s  —  Click again or press Enter"
		_footer_status_label.text = sel_fmt % [selected_stg.stage_number, selected_stg.stage_name]


func _enter_stage(stage_num: int) -> void:
	if not visible or stage_num > PlayerProgress.max_unlocked_stage():
		return
	visible = false
	GameManager.start_stage(stage_num)


func _make_ledger_row(
	title_text: String,
	tag_text: String,
	tag_color: Color,
	desc_text: String,
	lead_control: Control,
	buttons: Array[Button],
	min_height: int,
	add_rule: bool
) -> VBoxContainer:
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override(&"separation", 0)

	var pad := MarginContainer.new()
	pad.custom_minimum_size = Vector2(0, min_height)
	pad.add_theme_constant_override(&"margin_left", 4)
	pad.add_theme_constant_override(&"margin_top", 7)
	pad.add_theme_constant_override(&"margin_right", 4)
	pad.add_theme_constant_override(&"margin_bottom", 7)
	wrap.add_child(pad)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override(&"separation", 14)
	pad.add_child(hbox)

	if lead_control != null:
		hbox.add_child(lead_control)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text_col.add_theme_constant_override(&"separation", 2)
	hbox.add_child(text_col)

	var title_line := HBoxContainer.new()
	title_line.add_theme_constant_override(&"separation", 10)
	text_col.add_child(title_line)

	var t_lbl := Label.new()
	t_lbl.text = title_text
	NocturneUI.apply_font(t_lbl, NocturneUI.font_display(), 14, NocturneUI.BONE)
	title_line.add_child(t_lbl)

	if tag_text != "":
		var tag_lbl := Label.new()
		tag_lbl.text = "·  " + tag_text
		tag_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		NocturneUI.apply_font(tag_lbl, NocturneUI.font_mono(), 10, tag_color)
		title_line.add_child(tag_lbl)

	var d_lbl := Label.new()
	d_lbl.text = desc_text
	d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	NocturneUI.apply_font(d_lbl, NocturneUI.font_body(), 12, NocturneUI.BONE_MUTED)
	text_col.add_child(d_lbl)

	if not buttons.is_empty():
		var btn_row := HBoxContainer.new()
		btn_row.add_theme_constant_override(&"separation", 8)
		btn_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn_row.alignment = BoxContainer.ALIGNMENT_END
		hbox.add_child(btn_row)
		for b in buttons:
			btn_row.add_child(b)

	if add_rule:
		wrap.add_child(NocturneUI.make_hairline())
	return wrap


func _close() -> void:
	visible = false
	closed.emit()


class _LockGlyph:
	extends Control
	var glyph_color: Color = Color("#746B5E")

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var cx := w * 0.5
		# Shackle arch
		draw_arc(Vector2(cx, h * 0.42), w * 0.28, PI, TAU, 12, glyph_color, 1.3)
		# Lock body
		draw_rect(Rect2(w * 0.14, h * 0.44, w * 0.72, h * 0.52), glyph_color, true)
		# Keyhole notch
		draw_circle(Vector2(cx, h * 0.68), w * 0.11, Color("#0E0C13"))
