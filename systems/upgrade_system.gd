extends Node

signal choices_generated(choices: Array)

var player: Node

var _weapon_catalog: Array[WeaponData] = []
var _passive_catalog: Array[PassiveData] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_weapon_catalog = [
		load("res://data/weapons/ofuda_barrage.tres") as WeaponData,
		load("res://data/weapons/royal_sword.tres") as WeaponData,
		load("res://data/weapons/eclipse_slash.tres") as WeaponData,
		load("res://data/weapons/spirit_lanterns.tres") as WeaponData,
		load("res://data/weapons/astral_grimoire.tres") as WeaponData,
		load("res://data/weapons/katana_iaido.tres") as WeaponData,
	]
	_passive_catalog = [
		load("res://data/passives/crimson_rosary.tres") as PassiveData,
		load("res://data/passives/cursed_ink.tres") as PassiveData,
		load("res://data/passives/phantom_tabi.tres") as PassiveData,
		load("res://data/passives/soul_bell.tres") as PassiveData,
	]
	EventBus.player_leveled_up.connect(_on_player_leveled_up)


func setup(target_player: Node) -> void:
	player = target_player


func get_starting_weapon() -> WeaponData:
	return _weapon_catalog[0]


func _on_player_leveled_up(_new_level: int) -> void:
	if player == null or not is_instance_valid(player):
		return
	var choices := _build_choices(3)
	GameManager.set_state(GameManager.GameState.LEVEL_UP)
	choices_generated.emit(choices)


func apply_choice(choice: Dictionary) -> void:
	GameManager.set_state(GameManager.GameState.PLAYING)
	if player == null or not is_instance_valid(player):
		return

	var kind: StringName = choice.get("kind", &"")
	match kind:
		&"weapon":
			player.call(&"equip_or_upgrade_weapon", choice["data"])
		&"passive":
			player.call(&"equip_or_upgrade_passive", choice["data"])
		&"offering":
			player.call(&"apply_blood_offering")


func _build_choices(count: int) -> Array:
	var pool: Array[Dictionary] = []
	var wpn_ctrl := player.get_node_or_null("WeaponController") as WeaponController
	var basic_atk := player.get_node_or_null("BasicAttack3D")

	var equipped_3d_wpn: WeaponData = basic_atk.get(&"weapon_data") as WeaponData if basic_atk != null else null
	for wpn in _weapon_catalog:
		if wpn == null:
			continue
		if basic_atk != null and equipped_3d_wpn != null and wpn.id != equipped_3d_wpn.id:
			continue
		var cur_lvl := 0
		if basic_atk != null:
			cur_lvl = int(basic_atk.call(&"get_weapon_level", wpn.id))
		elif wpn_ctrl != null:
			cur_lvl = wpn_ctrl.get_weapon_level(wpn.id)
		if cur_lvl >= wpn.max_level:
			continue
		var next_lvl := cur_lvl + 1
		var desc := wpn.description
		if next_lvl - 1 < wpn.level_descriptions.size():
			desc = wpn.level_descriptions[next_lvl - 1]
		pool.append({
			"kind": &"weapon",
			"data": wpn,
			"title": wpn.display_name,
			"subtitle": "NEW WEAPON" if cur_lvl == 0 else ("LV %d -> %d" % [cur_lvl, next_lvl]),
			"description": desc,
			"accent": wpn.accent_color,
			"badge": "WEAPON",
		})

	for pas in _passive_catalog:
		if pas == null:
			continue
		var cur_lvl: int = int(player.call(&"get_passive_level", pas.id))
		if cur_lvl >= pas.max_level:
			continue
		var next_lvl := cur_lvl + 1
		pool.append({
			"kind": &"passive",
			"data": pas,
			"title": pas.display_name,
			"subtitle": "NEW RELIC" if cur_lvl == 0 else ("LV %d -> %d" % [cur_lvl, next_lvl]),
			"description": pas.description,
			"accent": pas.accent_color,
			"badge": "PASSIVE",
		})

	pool.shuffle()
	var selected := pool.slice(0, mini(count, pool.size()))

	while selected.size() < count:
		selected.append({
			"kind": &"offering",
			"data": null,
			"title": "Blood Offering",
			"subtitle": "BLESSING",
			"description": "Restore 25 HP and gain +5% permanent Weapon Damage.",
			"accent": Color(0.92, 0.22, 0.34, 1.0),
			"badge": "OFFERING",
		})

	return selected
