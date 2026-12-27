# Audit & Status Pembaruan Nama NPC — Nocturne Seal

> **Status:** **DITERAPKAN** (data, label, judul, dan dialog saja; folder sprite karakter tetap **TERKUNCI**, 0 berkas PNG diubah).

## 1. NPC Interior 12 Bangunan (13 NPC)

| Bangunan | ID NPC di Data | Nama di Dialog & Label | Berkas Sprite Baru | Ada di Data Mana | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `blacksmith` | `mode: &"enhance"` | **Borin** (`Toko Enhance`) | `assets/sprites/npcs/blacksmith.png` | `building_interior.gd`, `kingdom_lobby_3d_builder.gd` | **COCOK** |
| `guild_hall` | `mode: &"guild"` | **Aldric** (`Guildmaster`) | `assets/sprites/npcs/guildmaster.png` | `building_interior.gd`, `kingdom_lobby_3d_builder.gd` | **COCOK** |
| `armory` | `mode: &"weapons"` | **Seraphina** (`Toko Senjata`) | `assets/sprites/npcs/weapon_merchant.png` | `building_interior.gd`, `kingdom_lobby_3d_builder.gd` | **COCOK** |
| `apothecary` | `mode: &"potions"` | **Vespera** (`Toko Ramuan`) | `assets/sprites/npcs/alchemist.png` | `building_interior.gd`, `kingdom_lobby_3d_builder.gd` | **COCOK** |
| `tavern` *(utama)* | `tavern_keeper` | **Brenna** (`Innkeeper · Kasir`) | `assets/sprites/npcs/tavern_cashier.png` | `building_interior.gd`, `kingdom_npcs.json` | **DIPERBARUI** (`Bram` -> `Brenna`) |
| `tavern` *(ekstra)* | `tavern_server` | **Hana** (`Pelayan Bir`) | `assets/sprites/npcs/tavern_server.png` | `building_interior.gd` (`extra_npcs`), `kingdom_npcs.json` | **COCOK** |
| `library` | `librarian` | **Aurel** (`Royal Librarian`) | `assets/sprites/npcs/librarian_boy.png` | `building_interior.gd`, `kingdom_npcs.json` | **DIPERBARUI** (`Aurelia` -> `Aurel`) |
| `noble_manor` | `noble_lord` | **Lord Valerian** (`Royal Nobleman`) | `assets/sprites/npcs/noble_elder.png` | `building_interior.gd`, `kingdom_npcs.json` | **COCOK** |
| `market_hall` | `market_vendor` | **Pip** (`Market Merchant`) | `assets/sprites/npcs/market_merchant.png` | `building_interior.gd`, `kingdom_npcs.json` | **COCOK** |
| `house_sw` | `merchant_house` | **Mira** (`Artisan`) | `assets/sprites/npcs/artisan_mira.png` | `building_interior.gd`, `kingdom_lobby_3d_builder.gd`, `kingdom_npcs.json` | **COCOK** |
| `house_se` | `retired_knight` | **Sir Rowan** (`Retired Knight`) | `assets/sprites/npcs/royal_guard.png` | `building_interior.gd`, `kingdom_lobby_3d_builder.gd`, `kingdom_npcs.json` | **COCOK** |
| `cottage_sw` | `herbalist_nona` | **Nona** (`Night Botanist`) | `assets/sprites/npcs/botanist_nona.png` | `building_interior.gd`, `kingdom_lobby_3d_builder.gd`, `kingdom_npcs.json` | **COCOK** |
| `cottage_se` | `baker_otto` *(ID tetap)* | **Ottilie** (`Midnight Baker`) — *TOKO ROTI MALAM OTTILIE* | `assets/sprites/npcs/baker_girl.png` | `building_interior.gd`, `kingdom_lobby_3d_builder.gd`, `kingdom_map.gd`, `kingdom_npcs.json` | **DIPERBARUI** (`Otto` -> `Ottilie`) |

---

## 2. NPC Jalanan Kota (`stages/kingdom_lobby.tscn` — 15 NPC)

| Lokasi / Node | ID NPC di Data | Nama di Dialog & Label | Berkas Sprite Aktif | Ada di Data Mana | Status & Catatan Duplikasi |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `GuardNPC` | `royal_guard` | **Sir Gareth** (`Royal Guard`) | `royal_guard.png` | `kingdom_lobby.tscn`, `kingdom_npcs.json` | **COCOK** |
| `BardNPC` | `town_bard` | **Lyon** (`Night Minstrel`) | `town_bard.png` | `kingdom_lobby.tscn`, `kingdom_npcs.json` | **DIPERBARUI** (`Lyra` -> `Lyon`) |
| `ScholarNPC` | `wandering_scholar` | **Master Corvus** (`Royal Arcanist`) | `villager_male_2.png` | `kingdom_lobby.tscn`, `kingdom_npcs.json` | **DIPERBARUI** (`sprite_key`: `alchemist` -> `villager_male_2`) |
| `VillagerNPC` | `night_villager` | **Elena** (`Warga Kota`) | `villager_female_1.png` | `kingdom_lobby.tscn`, `kingdom_npcs.json` | **DIPERBARUI** (`sprite_key`: `town_bard` -> `villager_female_1`) |
| `SidewalkPatronA` | `sidewalk_patron_a` | **Warga Malam** (`Pedagang Keliling`) | `royal_guard.png` *(tetap)* | `kingdom_lobby.tscn`, `kingdom_npcs.json` | **SPEAKER DIPERBARUI** — *Catatan duplikasi:* `royal_guard.png` menduplikasi Sir Gareth/Sir Rowan; **usulan alternatif:** `villager_male_3` atau `market_merchant` (belum diubah). |
| `SidewalkPatronB` | `sidewalk_patron_b` | **Penjelajah** (`Petualang Kota`) | `weapon_merchant.png` *(tetap)* | `kingdom_lobby.tscn`, `kingdom_npcs.json` | **SPEAKER DIPERBARUI** — *Catatan duplikasi:* `weapon_merchant.png` menduplikasi Seraphina (Armory); **usulan alternatif:** `villager_male_1` atau `villager_female_2` (belum diubah). |
| `StreetMale1..3` | `town_citizen_m` | **Raka**, **Daren**, **Galan** | `villager_male_1..3.png` | `kingdom_lobby.tscn`, `kingdom_npcs.json` | **COCOK** |
| `StreetFemale1..3` | `town_citizen_f` | **Clara**, **Sera**, **Lina** | `villager_female_1..3.png` | `kingdom_lobby.tscn`, `kingdom_npcs.json` | **COCOK** |
| `ChildPlay1..2`, `ChildWalk1` | `child_playing`, `child_walking` | **Tobi**, **Mimi**, **Kiko** | `child_play_1..2.png`, `child_walk.png` | `kingdom_lobby.tscn`, `kingdom_npcs.json` | **COCOK** |
