class_name NocturneLoc
extends RefCounted

const SETTINGS_PATH := "user://nocturne_settings.cfg"
const LOCALE_EN := "en"
const LOCALE_ID := "id"

static var _loaded: bool = false
static var _locale: String = LOCALE_EN

const STRINGS := {
	# --- Common / Language ---
	"lang_name": {"en": "English", "id": "Bahasa Indonesia"},
	"on": {"en": "ON", "id": "AKTIF"},
	"off": {"en": "OFF", "id": "MATI"},
	"close_esc": {"en": "CLOSE (ESC)", "id": "TUTUP (ESC)"},
	"back_esc": {"en": "BACK (ESC)", "id": "KEMBALI (ESC)"},
	"close_c_esc": {"en": "CLOSE (C / ESC)", "id": "TUTUP (C / ESC)"},
	"gold_suffix": {"en": "%d Gold", "id": "%d Gold"},

	# --- Settings ---
	"settings_title": {"en": "SETTINGS", "id": "PENGATURAN"},
	"settings_audio": {"en": "AUDIO", "id": "AUDIO"},
	"settings_master": {"en": "Master Volume", "id": "Volume Utama"},
	"settings_music": {"en": "Music", "id": "Musik"},
	"settings_sfx": {"en": "Sound Effects", "id": "Efek Suara"},
	"settings_mute_all": {"en": "Mute All Audio", "id": "Bisukan Semua Audio"},
	"settings_display": {"en": "DISPLAY", "id": "TAMPILAN"},
	"settings_fullscreen": {"en": "Fullscreen", "id": "Layar Penuh"},
	"settings_language": {"en": "Language", "id": "Bahasa"},
	"settings_controls": {"en": "CONTROLS & KEYBINDS", "id": "KONTROL & TOMBOL"},
	"settings_reset": {"en": "RESET DEFAULTS", "id": "RESET BAWAAN"},
	"kb_move": {"en": "Move", "id": "Gerak"},
	"kb_aim": {"en": "Aim & Attack", "id": "Bidik & Serang"},
	"kb_dash": {"en": "Shadow Step (Dash)", "id": "Langkah Bayangan (Dash)"},
	"kb_interact": {"en": "Interact / Enter", "id": "Interaksi / Masuk"},
	"kb_skills": {"en": "Active Skills", "id": "Skill Aktif"},
	"kb_pot_heal": {"en": "Health Potion", "id": "Ramuan Darah"},
	"kb_pot_fury": {"en": "Fury Elixir", "id": "Eliksir Murka"},
	"kb_pot_ward": {"en": "Ward Tonic", "id": "Tonik Pelindung"},
	"kb_guild_card": {"en": "Guild Card", "id": "Kartu Guild"},
	"kb_pause": {"en": "Pause / Back", "id": "Jeda / Kembali"},

	# --- Main Menu & Character Select ---
	"mm_eyebrow": {"en": "NIGHT SHRINE SURVIVORS · TEN CURSED REALMS", "id": "NIGHT SHRINE SURVIVORS · SEPULUH ALAM TERKUTUK"},
	"mm_switch_char": {"en": "SWITCH CHARACTER", "id": "GANTI KARAKTER"},
	"mm_tagline": {"en": "Purge 10 cursed realms beneath the crimson moon.", "id": "Sucikan 10 alam terkutuk di bawah rembulan merah."},
	"mm_status": {"en": "Guild License: %s (Lv.%d)  ·  %d Gold  ·  Unlocked: Lv.1–%d", "id": "Kartu Guild: %s (Lv.%d)  ·  %d Gold  ·  Terbuka: Lv.1–%d"},
	"mm_enter_kingdom": {"en": "ENTER ROYAL KINGDOM", "id": "MASUK IBU KOTA KERAJAAN"},
	"mm_quick_dungeon": {"en": "QUICK DUNGEON (1 - 10)", "id": "DUNGEON CEPAT (1 - 10)"},
	"mm_settings": {"en": "SETTINGS", "id": "PENGATURAN"},
	"mm_quit": {"en": "QUIT", "id": "KELUAR"},
	"mm_nav_hint": {"en": "Arrow Keys / Mouse to Navigate · Enter to Confirm", "id": "Tombol Panah / Mouse untuk Navigasi · Enter untuk Konfirmasi"},
	"mm_active_exorcist": {"en": "ACTIVE EXORCIST", "id": "EXORCIST AKTIF"},
	"mm_choose_exorcist": {"en": "CHOOSE YOUR EXORCIST", "id": "PILIH EXORCIST KAMU"},
	"mm_choose_sub": {"en": "Select your sworn exorcist. Your choice is saved automatically.", "id": "Pilih exorcist sumpahmu. Pilihan disimpan otomatis."},
	"mm_select_grace": {"en": "SELECT GRACE", "id": "PILIH GRACE"},
	"mm_select_gavin": {"en": "SELECT GAVIN", "id": "PILIH GAVIN"},
	"mm_quick_title": {"en": "NORTH GATE · QUICK DUNGEON", "id": "GERBANG UTARA · DUNGEON CEPAT"},
	"mm_quick_sub": {"en": "Select an unlocked realm to enter the hunt.", "id": "Pilih alam yang telah terbuka untuk memulai perburuan."},
	"mm_enter_level": {"en": "ENTER LEVEL %d", "id": "MASUK LEVEL %d"},

	# --- Pause Menu ---
	"pause_title": {"en": "RITUAL PAUSED", "id": "RITUAL DIJEDA"},
	"pause_resume": {"en": "RESUME (ESC)", "id": "LANJUTKAN (ESC)"},
	"pause_settings": {"en": "SETTINGS", "id": "PENGATURAN"},
	"pause_restart": {"en": "RESTART RUN", "id": "ULANGI PERBURUAN"},
	"pause_lobby": {"en": "RETURN TO ROYAL CAPITAL", "id": "KEMBALI KE IBU KOTA"},
	"pause_menu": {"en": "RETURN TO MAIN MENU", "id": "KEMBALI KE MENU UTAMA"},
	"pause_hint": {"en": "ARROW KEYS / MOUSE  ·  ENTER TO CONFIRM  ·  ESC TO RESUME", "id": "TOMBOL PANAH / MOUSE  ·  ENTER KONFIRMASI  ·  ESC LANJUT"},

	# --- Combat HUD ---
	"hud_active_seals": {"en": "ACTIVE SEALS", "id": "SEGEL AKTIF"},
	"hud_exorcised": {"en": "EXORCISED: %d", "id": "DIMUSNAHKAN: %d"},
	"hud_level_prefix": {"en": "LEVEL %d", "id": "LEVEL %d"},
	"hud_ready": {"en": "READY", "id": "SIAP"},
	"hud_recharging": {"en": "Recharging", "id": "Mengisi ulang"},
	"hud_dash_ready": {"en": "Ready", "id": "Siap"},
	"hud_locked": {"en": "Locked", "id": "Terkunci"},
	"hud_locked_upper": {"en": "LOCKED", "id": "TERKUNCI"},
	"hud_active": {"en": "ACTIVE", "id": "AKTIF"},
	"hud_slot": {"en": "Slot %d", "id": "Slot %d"},
	"hud_controls_hint": {"en": "WASD Move · Mouse Aim · 1–3 Skills · Space Dash · Esc Pause", "id": "WASD Gerak · Mouse Bidik · 1–3 Skill · Space Dash · Esc Jeda"},
	"hud_defeat_boss": {"en": "DEFEAT THE BOSS", "id": "KALAHKAN BOSS"},
	"hud_pot_heal": {"en": "Heal", "id": "Darah"},
	"hud_pot_fury": {"en": "Fury", "id": "Murka"},
	"hud_pot_ward": {"en": "Ward", "id": "Perisai"},

	# --- Level-Up Modal ---
	"lvl_title": {"en": "AWAKEN OCCULT SEAL", "id": "BANGKITKAN SEGEL GHAIB"},
	"lvl_sub": {"en": "Choose a blessing · Keys 1, 2, 3", "id": "Pilih sebuah berkah · Tombol 1, 2, 3"},
	"lvl_awaken": {"en": "AWAKEN", "id": "BANGKITKAN"},
	"lvl_hint": {"en": "or Click to Awaken", "id": "atau Klik untuk Membangkitkan"},

	# --- Stage Clear & Game Over ---
	"sc_cleared": {"en": "LEVEL %d CLEARED", "id": "LEVEL %d SELESAI"},
	"sc_all_cleared": {"en": "ALL 10 SEALS PURGED", "id": "SELURUH 10 SEGEL SUCI"},
	"sc_time": {"en": "Time", "id": "Waktu"},
	"sc_level": {"en": "Level Reached", "id": "Level Tercapai"},
	"sc_exorcised": {"en": "Fiends Exorcised", "id": "Iblis Dimusnahkan"},
	"sc_gold": {"en": "Gold Earned", "id": "Gold Diperoleh"},
	"sc_next": {"en": "NEXT: LEVEL %d", "id": "LANJUT: LEVEL %d"},
	"sc_replay": {"en": "REPLAY STAGE", "id": "ULANGI LEVEL"},
	"go_title": {"en": "SEAL SHATTERED", "id": "SEGEL HANCUR"},
	"go_survived": {"en": "Survived", "id": "Bertahan"},
	"go_retry": {"en": "TRY AGAIN", "id": "COBA LAGI"},
	"return_capital": {"en": "RETURN TO ROYAL CAPITAL", "id": "KEMBALI KE IBU KOTA"},
	"return_menu": {"en": "RETURN TO MAIN MENU", "id": "KEMBALI KE MENU UTAMA"},

	# --- Dialogue Box ---
	"dlg_continue": {"en": "Continue", "id": "Lanjut"},
	"dlg_close": {"en": "Close", "id": "Tutup"},

	# --- Lobby HUD ---
	"lobby_default_loc": {"en": "ROYAL CAPITAL · MOONLIT NIGHT", "id": "IBU KOTA KERAJAAN · MALAM BERBULAN"},
	"lobby_contract_none": {"en": "Active Contract: None — Visit the Guildmaster in the northeast", "id": "Misi Aktif: Belum ada — Kunjungi Guildmaster di timur laut"},
	"lobby_contract_done": {"en": "Contract COMPLETE: %s — Claim reward at the Guild Hall!", "id": "Misi SELESAI: %s — Klaim upah di Guild Hall!"},
	"lobby_contract_prog": {"en": "Active Contract: %s (%d / %d) · Reward %d G", "id": "Misi Aktif: %s (%d / %d) · Upah %d G"},
	"lobby_guild_license": {"en": "Guild License: %s · Lv.%d", "id": "Kartu Guild: %s · Lv.%d"},
	"lobby_guild_card": {"en": "GUILD CARD", "id": "KARTU GUILD"},

	# --- Guild Card Modal ---
	"gc_header": {"en": "ROYAL ADVENTURER'S GUILD LICENSE", "id": "LISENSI KARTU GUILD KERAJAAN"},
	"gc_level": {"en": "GUILD LICENSE LEVEL %d / %d", "id": "KARTU GUILD LEVEL %d / %d"},
	"gc_max_rank": {"en": "MAX GUILD RANK", "id": "RANK GUILD MAKSIMAL"},
	"gc_cardholder": {"en": "Cardholder", "id": "Pemegang Kartu"},
	"gc_access": {"en": "Dungeon Access", "id": "Akses Gerbang Dungeon"},
	"gc_access_val": {"en": "Level 1 – Level %d", "id": "Level 1 – Level %d"},
	"gc_treasury": {"en": "Royal Treasury", "id": "Kekayaan Kerajaan"},
	"gc_equipped": {"en": "Equipped Seal", "id": "Senjata Terpasang"},
	"gc_enhance": {"en": "Forge Enhancement", "id": "Enhance Tempa"},

	# --- Kingdom Shop Modal ---
	"shop_treasury": {"en": "TREASURY", "id": "KAS"},
	"shop_enhance_title": {"en": "BLACKSMITH FORGE", "id": "TEMPA PANDAI BESI"},
	"shop_enhance_sub": {"en": "Temper permanent upgrades carried into every cursed realm.", "id": "Tempa peningkatan permanen yang terbawa ke setiap dungeon."},
	"shop_weapons_title": {"en": "ROYAL ARMORY", "id": "GUDANG SENJATA KERAJAAN"},
	"shop_weapons_sub": {"en": "Buy, sell (60% refund), and equip starting seals for the hunt.", "id": "Beli, jual (refund 60%), dan pasang senjata awal untuk berburu."},
	"shop_potions_title": {"en": "ALCHEMIST APOTHECARY", "id": "APOTEK ALKEMIS"},
	"shop_potions_sub": {"en": "Stock elixirs for combat — drink with [Q], [E], and [R].", "id": "Beli ramuan untuk bertempur — minum dengan [Q], [E], dan [R]."},
	"shop_guild_title": {"en": "ADVENTURER'S GUILD · CONTRACTS", "id": "GUILD PETUALANG · MISI"},
	"shop_guild_sub": {"en": "Accept hunt contracts to earn Gold and raise your Guild License rank.", "id": "Ambil kontrak misi untuk memperoleh Gold dan menaikkan rank Kartu Guild."},
	"shop_gate_title": {"en": "NORTH GATE · CURSED REALMS", "id": "GERBANG UTARA · ALAM TERKUTUK"},
	"shop_gate_sub": {"en": "Raise your Guild License rank to break the seals on deeper realms.", "id": "Naikkan level Kartu Guild untuk membuka segel alam lebih dalam."},
	"shop_equipped": {"en": "EQUIPPED", "id": "TERPASANG"},
	"shop_equip": {"en": "EQUIP", "id": "PASANG"},
	"shop_buy": {"en": "BUY · %d G", "id": "BELI · %d G"},
	"shop_sell": {"en": "SELL · +%d G", "id": "JUAL · +%d G"},
	"shop_unlocked": {"en": "UNLOCKED", "id": "TERBUKA"},
	"shop_locked": {"en": "LOCKED", "id": "TERKUNCI"},
	"shop_enter_realm": {"en": "ENTER REALM", "id": "MASUK ALAM"},
	"shop_req_lv": {"en": "Req. Lv.%d", "id": "Butuh Lv.%d"},
}


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		var saved := str(cfg.get_value("general", "locale", LOCALE_EN))
		if saved == LOCALE_EN or saved == LOCALE_ID:
			_locale = saved
	TranslationServer.set_locale(_locale)


static func get_locale() -> String:
	_ensure_loaded()
	return _locale


static func is_indonesian() -> bool:
	return get_locale() == LOCALE_ID


static func set_locale(new_locale: String) -> void:
	_ensure_loaded()
	var target := LOCALE_ID if new_locale == LOCALE_ID else LOCALE_EN
	if target == _locale:
		return
	_locale = target
	TranslationServer.set_locale(_locale)
	if OS.get_environment("NOCTURNE_NO_SAVE") != "1":
		var cfg := ConfigFile.new()
		cfg.load(SETTINGS_PATH)
		cfg.set_value("general", "locale", _locale)
		cfg.save(SETTINGS_PATH)
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		var eb := tree.root.get_node_or_null("EventBus")
		if eb != null and eb.has_signal(&"language_changed"):
			eb.emit_signal(&"language_changed", _locale)


static func toggle_locale() -> String:
	set_locale(LOCALE_EN if is_indonesian() else LOCALE_ID)
	return _locale


static func t(key: String, fallback: String = "") -> String:
	_ensure_loaded()
	if STRINGS.has(key):
		var entry: Dictionary = STRINGS[key]
		if entry.has(_locale):
			return str(entry[_locale])
		if entry.has(LOCALE_EN):
			return str(entry[LOCALE_EN])
	return fallback if not fallback.is_empty() else key


static func tf(key: String, args: Array, fallback: String = "") -> String:
	return t(key, fallback) % args
