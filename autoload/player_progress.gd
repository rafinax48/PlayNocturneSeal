extends Node

signal progress_changed()
signal guild_rank_up(new_level: int, rank_title: String)

const SAVE_PATH := "user://nocturne_save.json"
const DEV_MODE_PATH := "user://dev_mode.flag"
const MAX_ENHANCE_LEVEL := 10
const MAX_GUILD_LEVEL := 10
const MC_FEMALE := "female"
const MC_MALE := "male"
const MC_FEMALE_SHEET_PATH := "res://assets/sprites/characters/mc_cewe_sheet.png"
const MC_MALE_SHEET_PATH := "res://assets/sprites/characters/mc_cowo_sheet.png"
const MC_FEMALE_COMBAT_SHEET_PATH := "res://assets/sprites/characters/mc_cewe_combat_sheet.png"
const MC_MALE_COMBAT_SHEET_PATH := "res://assets/sprites/characters/mc_cowo_combat_sheet.png"
const MC_FEMALE_GUN_ARM_PATH := "res://assets/sprites/characters/mc_cewe_gun_arm.png"
const MC_MALE_GUN_ARM_PATH := "res://assets/sprites/characters/mc_cowo_gun_arm.png"
const MC_FEMALE_WEAPON_ECLIPSE_PATH := "res://assets/sprites/characters/mc_cewe_weapon_eclipse.png"
const MC_MALE_WEAPON_ECLIPSE_PATH := "res://assets/sprites/characters/mc_cowo_weapon_eclipse.png"
const MC_FEMALE_WEAPON_LANTERN_PATH := "res://assets/sprites/characters/mc_cewe_weapon_lantern.png"
const MC_MALE_WEAPON_LANTERN_PATH := "res://assets/sprites/characters/mc_cowo_weapon_lantern.png"
const MC_FEMALE_WEAPON_SWORD_PATH := "res://assets/sprites/characters/mc_cewe_weapon_sword.png"
const MC_MALE_WEAPON_SWORD_PATH := "res://assets/sprites/characters/mc_cowo_weapon_sword.png"
const MC_FEMALE_WEAPON_GRIMOIRE_PATH := "res://assets/sprites/characters/mc_cewe_weapon_grimoire.png"
const MC_MALE_WEAPON_GRIMOIRE_PATH := "res://assets/sprites/characters/mc_cowo_weapon_grimoire.png"
const MC_FEMALE_WEAPON_KATANA_ARM_PATH := "res://assets/sprites/characters/battle_v2/mc_cewe_weapon_katana_arm.png"
const MC_MALE_WEAPON_KATANA_ARM_PATH := "res://assets/sprites/characters/battle_v2/mc_cowo_weapon_katana_arm.png"

const GUILD_RANKS := [
	{"level": 1, "code": "F-Rank", "title": "Iron Initiate", "color": Color(0.62, 0.64, 0.72, 1.0)},
	{"level": 2, "code": "E-Rank", "title": "Bronze Warden", "color": Color(0.78, 0.56, 0.36, 1.0)},
	{"level": 3, "code": "D-Rank", "title": "Silver Lantern", "color": Color(0.76, 0.84, 0.94, 1.0)},
	{"level": 4, "code": "C-Rank", "title": "Sapphire Seal", "color": Color(0.38, 0.72, 0.98, 1.0)},
	{"level": 5, "code": "B-Rank", "title": "Emerald Hunter", "color": Color(0.34, 0.88, 0.68, 1.0)},
	{"level": 6, "code": "A-Rank", "title": "Amethyst Knight", "color": Color(0.76, 0.46, 0.98, 1.0)},
	{"level": 7, "code": "A+-Rank", "title": "Gold Inquisitor", "color": Color(0.98, 0.8, 0.32, 1.0)},
	{"level": 8, "code": "S-Rank", "title": "Obsidian Champion", "color": Color(0.45, 0.9, 1.0, 1.0)},
	{"level": 9, "code": "SS-Rank", "title": "Eclipse Sovereign", "color": Color(1.0, 0.58, 0.28, 1.0)},
	{"level": 10, "code": "EX-Rank", "title": "Royal Crimson Legend", "color": Color(1.0, 0.28, 0.44, 1.0)},
]

const WEAPON_SHOP_CATALOG := [
	{
		"id": &"ofuda_barrage",
		"resource_path": "res://data/weapons/ofuda_barrage.tres",
		"name": "Ofuda Barrage",
		"price": 0,
		"description": "Senapan segel kuil yang menembakkan jimat suci lurus ke arah bidikan.",
	},
	{
		"id": &"royal_sword",
		"resource_path": "res://data/weapons/royal_sword.tres",
		"name": "Nocturne Greatsword (Pedang)",
		"price": 120,
		"description": "Pedang baja perak ksatria malam — menebas luas dengan gelombang pedang emas menembus musuh.",
	},
	{
		"id": &"eclipse_slash",
		"resource_path": "res://data/weapons/eclipse_slash.tres",
		"name": "Eclipse Slash",
		"price": 140,
		"description": "Bilah bulan sabit obsidian-merah yang menebas bayangan dan melukai musuh.",
	},
	{
		"id": &"spirit_lanterns",
		"resource_path": "res://data/weapons/spirit_lanterns.tres",
		"name": "Spirit Lanterns",
		"price": 160,
		"description": "Tongkat lentera arwah Hitodama yang melontarkan api roh biru membara.",
	},
	{
		"id": &"astral_grimoire",
		"resource_path": "res://data/weapons/astral_grimoire.tres",
		"name": "Astral Grimoire (Buku Sihir)",
		"price": 180,
		"description": "Buku sihir kuno berjilid emas — memanggil rentetan peluru bintang ungu-emas cepat.",
	},
	{
		"id": &"katana_iaido",
		"resource_path": "res://data/weapons/katana_iaido.tres",
		"name": "Moonshadow Iaido (Katana)",
		"price": 200,
		"description": "Katana bulan perak berteknik hunus cepat — membuka skill [1] Iai Flash Draw.",
	},
]

const POTION_CATALOG := [
	{
		"id": &"health",
		"name": "Crimson Vitality Vial",
		"hotkey": "Q",
		"price": 40,
		"max_stack": 5,
		"description": "Restores 55 HP instantly inside the dungeon.",
		"accent": Color(0.95, 0.28, 0.42, 1.0),
	},
	{
		"id": &"fury",
		"name": "Arcane Fury Elixir",
		"hotkey": "E",
		"price": 65,
		"max_stack": 3,
		"description": "+40% Weapon Damage for 14 seconds inside the dungeon.",
		"accent": Color(0.84, 0.38, 0.98, 1.0),
	},
	{
		"id": &"ward",
		"name": "Shadow Ward Tonic",
		"hotkey": "R",
		"price": 55,
		"max_stack": 3,
		"description": "+35% Speed & 2.5s invulnerability inside the dungeon.",
		"accent": Color(0.36, 0.84, 0.98, 1.0),
	},
]

var gold: int = 150
var owned_weapons: Array[String] = ["ofuda_barrage"]
var equipped_weapon_id: StringName = &"ofuda_barrage"

var enhance_weapon: int = 0
var enhance_armor: int = 0
var enhance_boots: int = 0

var potions: Dictionary = {
	"health": 1,
	"fury": 0,
	"ward": 0,
}

var guild_level: int = 1
var guild_xp: int = 0
var active_mission: Dictionary = {}
var selected_mc: String = ""


func _ready() -> void:
	load_progress()


func has_selected_mc() -> bool:
	return selected_mc == MC_FEMALE or selected_mc == MC_MALE


func set_selected_mc(mc_id: String) -> void:
	if mc_id != MC_FEMALE and mc_id != MC_MALE:
		return
	selected_mc = mc_id
	save_progress()
	progress_changed.emit()


func get_selected_mc_sheet_path() -> String:
	if selected_mc == MC_MALE:
		return MC_MALE_SHEET_PATH
	return MC_FEMALE_SHEET_PATH


func get_selected_mc_combat_sheet_path() -> String:
	if selected_mc == MC_MALE:
		return MC_MALE_COMBAT_SHEET_PATH
	return MC_FEMALE_COMBAT_SHEET_PATH


func get_selected_mc_gun_arm_path() -> String:
	return get_selected_mc_weapon_arm_path(equipped_weapon_id)


func get_selected_mc_weapon_arm_path(weapon_id: StringName = &"ofuda_barrage") -> String:
	var is_male := (selected_mc == MC_MALE)
	match weapon_id:
		&"royal_sword":
			return MC_MALE_WEAPON_SWORD_PATH if is_male else MC_FEMALE_WEAPON_SWORD_PATH
		&"astral_grimoire":
			return MC_MALE_WEAPON_GRIMOIRE_PATH if is_male else MC_FEMALE_WEAPON_GRIMOIRE_PATH
		&"eclipse_slash":
			return MC_MALE_WEAPON_ECLIPSE_PATH if is_male else MC_FEMALE_WEAPON_ECLIPSE_PATH
		&"spirit_lanterns":
			return MC_MALE_WEAPON_LANTERN_PATH if is_male else MC_FEMALE_WEAPON_LANTERN_PATH
		&"katana_iaido":
			return MC_MALE_WEAPON_KATANA_ARM_PATH if is_male else MC_FEMALE_WEAPON_KATANA_ARM_PATH
		_:
			return MC_MALE_GUN_ARM_PATH if is_male else MC_FEMALE_GUN_ARM_PATH


func get_selected_mc_name() -> String:
	if selected_mc == MC_MALE:
		return "Gavin"
	return "Grace"


func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	gold += amount
	save_progress()
	progress_changed.emit()


func spend_gold(amount: int) -> bool:
	if amount < 0 or gold < amount:
		return false
	gold -= amount
	save_progress()
	progress_changed.emit()
	return true


func get_guild_xp_required(lvl: int = -1) -> int:
	var target := guild_level if lvl < 0 else lvl
	return 100 * maxi(1, target)


func get_guild_rank_info(lvl: int = -1) -> Dictionary:
	var target := clampi(guild_level if lvl < 0 else lvl, 1, MAX_GUILD_LEVEL)
	return GUILD_RANKS[target - 1]


func is_dev_mode() -> bool:
	return FileAccess.file_exists(DEV_MODE_PATH)


func max_unlocked_stage() -> int:
	if is_dev_mode():
		return MAX_GUILD_LEVEL
	return clampi(guild_level, 1, MAX_GUILD_LEVEL)


func add_guild_xp(amount: int) -> bool:
	if amount <= 0 or guild_level >= MAX_GUILD_LEVEL:
		return false
	guild_xp += amount
	var leveled := false
	while guild_level < MAX_GUILD_LEVEL:
		var req := get_guild_xp_required(guild_level)
		if guild_xp < req:
			break
		guild_xp -= req
		guild_level += 1
		leveled = true
		var info := get_guild_rank_info(guild_level)
		guild_rank_up.emit(guild_level, "%s · %s" % [info["code"], info["title"]])
	if guild_level >= MAX_GUILD_LEVEL:
		guild_xp = 0
	save_progress()
	progress_changed.emit()
	return leveled


func get_enhance_level(stat_key: StringName) -> int:
	match stat_key:
		&"weapon":
			return enhance_weapon
		&"armor":
			return enhance_armor
		&"boots":
			return enhance_boots
	return 0


func get_enhance_cost(stat_key: StringName) -> int:
	var lvl := get_enhance_level(stat_key)
	match stat_key:
		&"weapon":
			return 60 + lvl * 45
		&"armor":
			return 55 + lvl * 40
		&"boots":
			return 55 + lvl * 40
	return 999


func upgrade_enhancement(stat_key: StringName) -> bool:
	var lvl := get_enhance_level(stat_key)
	if lvl >= MAX_ENHANCE_LEVEL:
		return false
	var cost := get_enhance_cost(stat_key)
	if not spend_gold(cost):
		return false
	match stat_key:
		&"weapon":
			enhance_weapon += 1
		&"armor":
			enhance_armor += 1
		&"boots":
			enhance_boots += 1
	save_progress()
	progress_changed.emit()
	return true


func is_weapon_owned(weapon_id: StringName) -> bool:
	return owned_weapons.has(String(weapon_id))


func buy_weapon(weapon_id: StringName) -> bool:
	if is_weapon_owned(weapon_id):
		return equip_weapon(weapon_id)
	var price := _get_weapon_price(weapon_id)
	if price < 0 or not spend_gold(price):
		return false
	owned_weapons.append(String(weapon_id))
	equipped_weapon_id = weapon_id
	save_progress()
	progress_changed.emit()
	return true


func sell_weapon(weapon_id: StringName) -> bool:
	if not is_weapon_owned(weapon_id) or owned_weapons.size() <= 1:
		return false
	var refund := get_weapon_sell_price(weapon_id)
	owned_weapons.erase(String(weapon_id))
	if equipped_weapon_id == weapon_id:
		equipped_weapon_id = StringName(owned_weapons[0])
	add_gold(refund)
	return true


func equip_weapon(weapon_id: StringName) -> bool:
	if not is_weapon_owned(weapon_id):
		return false
	equipped_weapon_id = weapon_id
	save_progress()
	progress_changed.emit()
	return true


func get_weapon_sell_price(weapon_id: StringName) -> int:
	var price := _get_weapon_price(weapon_id)
	return maxi(10, roundi(float(price) * 0.6))


func get_equipped_weapon_path() -> String:
	for item in WEAPON_SHOP_CATALOG:
		if item["id"] == equipped_weapon_id:
			return str(item["resource_path"])
	return "res://data/weapons/ofuda_barrage.tres"


func _get_weapon_price(weapon_id: StringName) -> int:
	for item in WEAPON_SHOP_CATALOG:
		if item["id"] == weapon_id:
			return int(item["price"])
	return -1


func get_potion_count(potion_id: StringName) -> int:
	return int(potions.get(String(potion_id), 0))


func buy_potion(potion_id: StringName) -> bool:
	var key := String(potion_id)
	for item in POTION_CATALOG:
		if item["id"] == potion_id:
			var cur := get_potion_count(potion_id)
			var cap := int(item["max_stack"])
			var price := int(item["price"])
			if cur >= cap or not spend_gold(price):
				return false
			potions[key] = cur + 1
			save_progress()
			progress_changed.emit()
			return true
	return false


func consume_potion(potion_id: StringName) -> bool:
	var key := String(potion_id)
	var cur := get_potion_count(potion_id)
	if cur <= 0:
		return false
	potions[key] = cur - 1
	save_progress()
	progress_changed.emit()
	return true


func get_missions_for_level(lvl: int = -1) -> Array[Dictionary]:
	var target_lvl := clampi(guild_level if lvl < 0 else lvl, 1, MAX_GUILD_LEVEL)
	var kill_goal := 12 + target_lvl * 5
	var slayer_gold := 70 + target_lvl * 45
	var slayer_xp := 60 * target_lvl
	var purge_gold := 115 + target_lvl * 70
	var purge_xp := 100 * target_lvl

	return [
		{
			"id": "slayer_lv_%d" % target_lvl,
			"type": "kills",
			"target_stage": target_lvl,
			"title": "Hunt Order [Lv.%d]" % target_lvl,
			"description": "Exorcise %d fiends inside Level %d." % [kill_goal, target_lvl],
			"goal": kill_goal,
			"progress": 0,
			"reward_gold": slayer_gold,
			"reward_xp": slayer_xp,
		},
		{
			"id": "purge_lv_%d" % target_lvl,
			"type": "clear",
			"target_stage": target_lvl,
			"title": "Royal Seal Purge [Lv.%d]" % target_lvl,
			"description": "Survive and clear Level %d completely." % target_lvl,
			"goal": 1,
			"progress": 0,
			"reward_gold": purge_gold,
			"reward_xp": purge_xp,
		},
	]


func accept_mission(mission: Dictionary) -> void:
	active_mission = mission.duplicate(true)
	save_progress()
	progress_changed.emit()


func is_active_mission_complete() -> bool:
	if active_mission.is_empty():
		return false
	return int(active_mission.get("progress", 0)) >= int(active_mission.get("goal", 1))


func record_dungeon_kill(stage_num: int) -> void:
	if active_mission.is_empty():
		return
	if str(active_mission.get("type", "")) != "kills":
		return
	if stage_num < int(active_mission.get("target_stage", 1)):
		return
	var goal := int(active_mission.get("goal", 1))
	var cur := int(active_mission.get("progress", 0))
	if cur < goal:
		active_mission["progress"] = cur + 1
		save_progress()
		progress_changed.emit()


func record_stage_clear(stage_num: int) -> void:
	if active_mission.is_empty():
		return
	if str(active_mission.get("type", "")) != "clear":
		return
	if stage_num < int(active_mission.get("target_stage", 1)):
		return
	active_mission["progress"] = 1
	save_progress()
	progress_changed.emit()


func claim_mission_reward() -> Dictionary:
	if not is_active_mission_complete():
		return {}
	var reward_gold := int(active_mission.get("reward_gold", 0))
	var reward_xp := int(active_mission.get("reward_xp", 0))
	active_mission.clear()
	gold += reward_gold
	var ranked_up := add_guild_xp(reward_xp)
	save_progress()
	progress_changed.emit()
	return {
		"gold": reward_gold,
		"xp": reward_xp,
		"ranked_up": ranked_up,
		"new_level": guild_level,
	}


func award_run_gold(kills: int, stage_num: int, cleared: bool) -> int:
	var base := kills * 2 + (stage_num * 30 if cleared else stage_num * 5)
	if base > 0:
		add_gold(base)
	return base


func save_progress() -> void:
	if OS.get_environment("NOCTURNE_NO_SAVE") == "1":
		return
	var payload := {
		"gold": gold,
		"owned_weapons": owned_weapons,
		"equipped_weapon_id": String(equipped_weapon_id),
		"enhance_weapon": enhance_weapon,
		"enhance_armor": enhance_armor,
		"enhance_boots": enhance_boots,
		"potions": potions,
		"guild_level": guild_level,
		"guild_xp": guild_xp,
		"active_mission": active_mission,
		"selected_mc": selected_mc,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(payload))


func load_progress() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		return
	var data := parsed as Dictionary
	gold = int(data.get("gold", 150))

	var loaded_wpns: Variant = data.get("owned_weapons", ["ofuda_barrage"])
	if loaded_wpns is Array and not (loaded_wpns as Array).is_empty():
		owned_weapons.clear()
		for w in (loaded_wpns as Array):
			owned_weapons.append(str(w))

	equipped_weapon_id = StringName(str(data.get("equipped_weapon_id", "ofuda_barrage")))
	if not is_weapon_owned(equipped_weapon_id):
		equipped_weapon_id = StringName(owned_weapons[0])

	enhance_weapon = clampi(int(data.get("enhance_weapon", 0)), 0, MAX_ENHANCE_LEVEL)
	enhance_armor = clampi(int(data.get("enhance_armor", 0)), 0, MAX_ENHANCE_LEVEL)
	enhance_boots = clampi(int(data.get("enhance_boots", 0)), 0, MAX_ENHANCE_LEVEL)

	var loaded_pots: Variant = data.get("potions", {})
	if loaded_pots is Dictionary:
		for k in ["health", "fury", "ward"]:
			potions[k] = maxi(0, int((loaded_pots as Dictionary).get(k, potions[k])))

	guild_level = clampi(int(data.get("guild_level", 1)), 1, MAX_GUILD_LEVEL)
	guild_xp = maxi(0, int(data.get("guild_xp", 0)))

	var loaded_mission: Variant = data.get("active_mission", {})
	if loaded_mission is Dictionary:
		active_mission = (loaded_mission as Dictionary).duplicate(true)

	var loaded_mc := str(data.get("selected_mc", ""))
	selected_mc = loaded_mc if (loaded_mc == MC_FEMALE or loaded_mc == MC_MALE) else ""
