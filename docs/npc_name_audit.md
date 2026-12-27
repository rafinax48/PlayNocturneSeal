# Audit Nama NPC vs Sprite Karakter Baru — Nocturne Seal

> **Status:** HANYA AUDIT — belum ada nama NPC yang diubah di kode, scene, maupun JSON dialog. Pemilik proyek mengisi nama baru pada tabel di bagian bawah, baru kemudian diterapkan.

## 1. NPC Interior 12 Bangunan (13 NPC)

| Bangunan | ID NPC di Data | Nama di Dialog & Label | Berkas Sprite Baru | Ada di Data Mana | Status Kecocokan |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `blacksmith` | `mode: &"enhance"` *(toko)* | **Borin** (`Toko Enhance`) | `assets/sprites/npcs/blacksmith.png` | `stages/building_interior.gd`, `stages/kingdom_lobby_3d_builder.gd` | **COCOK** (pandai besi pria berjanggut + palu) |
| `guild_hall` | `mode: &"guild"` *(guild)* | **Aldric** (`Guildmaster`) | `assets/sprites/npcs/guildmaster.png` | `stages/building_interior.gd`, `stages/kingdom_lobby_3d_builder.gd` | **COCOK** (pria tua berjubah merah & gulungan) |
| `armory` | `mode: &"weapons"` *(toko)* | **Seraphina** (`Toko Senjata`) | `assets/sprites/npcs/weapon_merchant.png` | `stages/building_interior.gd`, `stages/kingdom_lobby_3d_builder.gd` | **COCOK** (ksatria wanita berzirah + pedang) |
| `apothecary` | `mode: &"potions"` *(toko)* | **Vespera** (`Toko Ramuan`) | `assets/sprites/npcs/alchemist.png` | `stages/building_interior.gd`, `stages/kingdom_lobby_3d_builder.gd` | **COCOK** (alkemis wanita berjubah ungu + ramuan) |
| `tavern` *(utama)* | `tavern_keeper` | **Bram** (`Innkeeper · Kasir`) | `assets/sprites/npcs/tavern_cashier.png` | `stages/building_interior.gd`, `data/dialogue/kingdom_npcs.json` | **TIDAK COCOK** — nama pria `"Bram"`, sprite kasir wanita bercelemek |
| `tavern` *(ekstra)* | `tavern_server` | **Hana** (`Pelayan Bir`) | `assets/sprites/npcs/tavern_server.png` | `stages/building_interior.gd` (`extra_npcs`), `data/dialogue/kingdom_npcs.json` | **COCOK** (pelayan wanita membawa nampan bir) |
| `library` | `librarian` | **Aurelia** (`Royal Librarian`) | `assets/sprites/npcs/librarian_boy.png` | `stages/building_interior.gd`, `data/dialogue/kingdom_npcs.json` | **TIDAK COCOK** — nama wanita `"Aurelia"`, sprite pustakawan pria muda |
| `noble_manor` | `noble_lord` | **Lord Valerian** (`Royal Nobleman`) | `assets/sprites/npcs/noble_elder.png` | `stages/building_interior.gd`, `data/dialogue/kingdom_npcs.json` | **COCOK** (pria bangsawan tua berjanggut) |
| `market_hall` | `market_vendor` | **Pip** (`Market Merchant`) | `assets/sprites/npcs/market_merchant.png` | `stages/building_interior.gd`, `data/dialogue/kingdom_npcs.json` | **COCOK** (pedagang bertudung gelap, nama netral) |
| `house_sw` | `merchant_house` | **Mira** (`Artisan`) | `assets/sprites/npcs/artisan_mira.png` | `stages/building_interior.gd`, `stages/kingdom_lobby_3d_builder.gd`, `data/dialogue/kingdom_npcs.json` | **COCOK** (pengrajin wanita) |
| `house_se` | `retired_knight` | **Sir Rowan** (`Retired Knight`) | `assets/sprites/npcs/royal_guard.png` | `stages/building_interior.gd`, `stages/kingdom_lobby_3d_builder.gd`, `data/dialogue/kingdom_npcs.json` | **COCOK** (ksatria berzirah penuh + tombak) |
| `cottage_sw` | `herbalist_nona` | **Nona** (`Night Botanist`) | `assets/sprites/npcs/botanist_nona.png` | `stages/building_interior.gd`, `stages/kingdom_lobby_3d_builder.gd`, `data/dialogue/kingdom_npcs.json` | **COCOK** (botanis wanita bertudung memegang bunga bulan) |
| `cottage_se` | `baker_otto` | **Otto** (`Midnight Baker`) | `assets/sprites/npcs/baker_girl.png` | `stages/building_interior.gd`, `stages/kingdom_lobby_3d_builder.gd`, `data/dialogue/kingdom_npcs.json` | **TIDAK COCOK** — nama pria `"Otto"` & judul toko `"TOKO ROTI MALAM OTTO"`, sprite tukang roti wanita |

---

## 2. NPC Jalanan Kota (`stages/kingdom_lobby.tscn` — 15 NPC)

| Lokasi / Node | ID NPC di Data | Nama di Dialog & Label | Berkas Sprite Baru | Ada di Data Mana | Status Kecocokan |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `kingdom_lobby` (`GuardNPC`) | `royal_guard` | **Sir Gareth** (`Royal Guard`) | `assets/sprites/npcs/royal_guard.png` | `stages/kingdom_lobby.tscn`, `data/dialogue/kingdom_npcs.json` | **COCOK** (penjaga gerbang berzirah) |
| `kingdom_lobby` (`BardNPC`) | `town_bard` | **Lyra** (`Night Minstrel`) | `assets/sprites/npcs/town_bard.png` | `stages/kingdom_lobby.tscn`, `data/dialogue/kingdom_npcs.json` | **CATATAN** — nama wanita `"Lyra"`, sprite bard pria muda bertopi & kecapi |
| `kingdom_lobby` (`ScholarNPC`) | `wandering_scholar` | **Master Corvus** (`Royal Arcanist`) | `assets/sprites/npcs/alchemist.png` | `stages/kingdom_lobby.tscn`, `data/dialogue/kingdom_npcs.json` | **TIDAK COCOK** — nama pria `"Master Corvus"`, memakai sprite `alchemist.png` (wanita, duplikat Vespera) |
| `kingdom_lobby` (`VillagerNPC`) | `night_villager` | **Elena** (`Warga Kota`) | `assets/sprites/npcs/town_bard.png` | `stages/kingdom_lobby.tscn`, `data/dialogue/kingdom_npcs.json` | **TIDAK COCOK** — nama wanita `"Elena"`, memakai sprite `town_bard.png` (pria membawa kecapi, duplikat Lyra) |
| `kingdom_lobby` (`SidewalkPatronA`) | `night_villager` | **Warga Malam** (`Pedagang Keliling`) | `assets/sprites/npcs/royal_guard.png` | `stages/kingdom_lobby.tscn`, `data/dialogue/kingdom_npcs.json` (`speaker: "Elena"`) | **TIDAK COCOK** — label `"Pedagang Keliling"`, dialog memanggil speaker `"Elena"`, sprite `royal_guard.png` |
| `kingdom_lobby` (`SidewalkPatronB`) | `town_bard` | **Penjelajah** (`Petualang Kota`) | `assets/sprites/npcs/weapon_merchant.png` | `stages/kingdom_lobby.tscn`, `data/dialogue/kingdom_npcs.json` (`speaker: "Lyra"`) | **TIDAK COCOK** — label `"Penjelajah"`, dialog memanggil speaker `"Lyra"`, sprite duplikat `weapon_merchant.png` |
| `kingdom_lobby` (`StreetMale1`) | `town_citizen_m` | **Raka** (`Warga Kota`) | `assets/sprites/npcs/villager_male_1.png` | `stages/kingdom_lobby.tscn`, `data/dialogue/kingdom_npcs.json` | **COCOK** (dialog speaker generik `"Warga Kota"`) |
| `kingdom_lobby` (`StreetMale2`) | `town_citizen_m` | **Daren** (`Warga Kota`) | `assets/sprites/npcs/villager_male_2.png` | `stages/kingdom_lobby.tscn`, `data/dialogue/kingdom_npcs.json` | **COCOK** |
| `kingdom_lobby` (`StreetMale3`) | `town_citizen_m` | **Galan** (`Warga Kota`) | `assets/sprites/npcs/villager_male_3.png` | `stages/kingdom_lobby.tscn`, `data/dialogue/kingdom_npcs.json` | **COCOK** |
| `kingdom_lobby` (`StreetFemale1`) | `town_citizen_f` | **Clara** (`Warga Kota`) | `assets/sprites/npcs/villager_female_1.png` | `stages/kingdom_lobby.tscn`, `data/dialogue/kingdom_npcs.json` | **COCOK** |
| `kingdom_lobby` (`StreetFemale2`) | `town_citizen_f` | **Sera** (`Warga Kota`) | `assets/sprites/npcs/villager_female_2.png` | `stages/kingdom_lobby.tscn`, `data/dialogue/kingdom_npcs.json` | **COCOK** |
| `kingdom_lobby` (`StreetFemale3`) | `town_citizen_f` | **Lina** (`Warga Kota`) | `assets/sprites/npcs/villager_female_3.png` | `stages/kingdom_lobby.tscn`, `data/dialogue/kingdom_npcs.json` | **COCOK** |
| `kingdom_lobby` (`ChildPlay1`) | `child_playing` | **Tobi** (`Sedang Bermain`) | `assets/sprites/npcs/child_play_1.png` | `stages/kingdom_lobby.tscn`, `data/dialogue/kingdom_npcs.json` | **COCOK** |
| `kingdom_lobby` (`ChildPlay2`) | `child_playing` | **Mimi** (`Sedang Bermain`) | `assets/sprites/npcs/child_play_2.png` | `stages/kingdom_lobby.tscn`, `data/dialogue/kingdom_npcs.json` | **COCOK** |
| `kingdom_lobby` (`ChildWalk1`) | `child_walking` | **Kiko** (`Anak Kota`) | `assets/sprites/npcs/child_walk.png` | `stages/kingdom_lobby.tscn`, `data/dialogue/kingdom_npcs.json` | **COCOK** |

---

## 3. Kolom Pengisian Nama Baru (Untuk Diisi Pemilik Proyek)

| Bangunan / Lokasi | ID Data Saat Ini | Nama Lama | Berkas Sprite | Nama Baru *(Isi di Sini)* | Catatan Tambahan *(Opsional)* |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `cottage_se` | `baker_otto` | Otto | `baker_girl.png` | `...` | *(Ubah juga judul `"TOKO ROTI MALAM ..."`?)* |
| `library` | `librarian` | Aurelia | `librarian_boy.png` | `...` | |
| `tavern` | `tavern_keeper` | Bram | `tavern_cashier.png` | `...` | |
| `kingdom_lobby` (`BardNPC`) | `town_bard` | Lyra | `town_bard.png` | `...` | *(Tetap Lyra atau ubah?)* |
| `kingdom_lobby` (`ScholarNPC`) | `wandering_scholar` | Master Corvus | `alchemist.png` | `...` | *(Atau ganti sprite_key ke warga lain?)* |
| `kingdom_lobby` (`VillagerNPC`) | `night_villager` | Elena | `town_bard.png` | `...` | *(Atau ganti sprite_key ke `villager_female_*`?)* |
| `kingdom_lobby` (`SidewalkPatronA`) | `night_villager` | Warga Malam | `royal_guard.png` | `...` | *(Dialog saat ini memakai speaker Elena)* |
| `kingdom_lobby` (`SidewalkPatronB`) | `town_bard` | Penjelajah | `weapon_merchant.png` | `...` | *(Dialog saat ini memakai speaker Lyra)* |
