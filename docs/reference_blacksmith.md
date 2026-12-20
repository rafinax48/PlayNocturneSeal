# Papan Referensi & Spesifikasi Teknis — Tahap 11: Bengkel Pandai Besi (`blacksmith`)

> [!IMPORTANT]
> **Status**: Langkah 1 (referensi web, spesifikasi, diagram skematik) dan Langkah 2 (kerangka eksterior & interior saja, **tanpa prop** dan **tanpa sprite khusus Borin**).
> Tidak ada gambar web yang diunduh ke `assets/`, dan tidak ada satu bangunan/game tertentu yang ditiru secara langsung.
> Prop interior/eksterior serta sprite `borin_blacksmith.png` menunggu persetujuan Tahap 11A sebelum lanjut ke Tahap 11B.

---

## 1. Informasi Kavling & Persona (Data Proyek Aktual)

| Atribut | Nilai di Proyek | Sumber |
|---|---|---|
| `building_id` | `blacksmith` *(menggantikan placeholder lama bata gelap ber-awning belang jingga tepat di kiri `noble_manor`)* | [`kingdom_lobby_3d_builder.gd`](../stages/kingdom_lobby_3d_builder.gd) |
| Nama & Peran | `Blacksmith Forge` — Toko Enhance · Borin | [`kingdom_lobby_3d_builder.gd`](../stages/kingdom_lobby_3d_builder.gd) |
| Posisi Kota | `x = -13.4, y = 0.0 (UPPER_Y), z_front = -12.6, door_z = -11.8, return_z = -10.5` | [`kingdom_lobby_3d_builder.gd`](../stages/kingdom_lobby_3d_builder.gd) |
| Ukuran Kavling | **`5.80 m (L) × 4.40 m (D)`** *(batas tinggi wajib **`< 5.62 m`** milik `library` → puncak cerobong **`5.22 m`**)* | [`kingdom_lobby_3d_builder.gd`](../stages/kingdom_lobby_3d_builder.gd) |
| Tetangga Kiri / Kanan | `tavern` (`x = -20.6`) / `noble_manor` (`x = -6.2`), lampu jalan di `x = -17.0` & `-9.8` | [`kingdom_lobby_3d_builder.gd`](../stages/kingdom_lobby_3d_builder.gd) |
| NPC & Mode Interaksi | **Borin** (`Toko Enhance`), `interaction_mode = &"enhance"` (membuka `KingdomShopModal` mode enhance) | [`building_interior.gd`](../stages/building_interior.gd) |
| Sprite Saat Ini | `&"blacksmith"` *(placeholder; sprite khusus `borin_blacksmith.png` dibuat di Tahap 11B)* | [`building_interior.gd`](../stages/building_interior.gd) |

---

## 2. Papan Referensi Web (Tautan Kanonis — Tanpa Mengunduh Gambar)

1. **Blacksmith & Forge (Wikipedia)**
   - Tautan:
     - <https://en.wikipedia.org/wiki/Blacksmith>
     - <https://en.wikipedia.org/wiki/Forge>
   - Yang diambil: prinsip ergonomis *"working triangle"* abad pertengahan (tungku/hearth, landasan di atas tunggul kayu, dan bak celup air/slack tub) serta cerobong & tudung asap batu/bata untuk membuang asap tebal.
2. **Finch Foundry (Devon, Inggris)**
   - Tautan: <https://en.wikipedia.org/wiki/Finch_Foundry>
   - Yang diambil: vernakular bengkel kerja Inggris — bangunan rendah melebar berbatu gelap/bata gosong, atap berjelaga miring, rangka kayu berat, dan cerobong industri kokoh.
3. **Anvil (Wikipedia)**
   - Tautan: <https://en.wikipedia.org/wiki/Anvil>
   - Yang diambil: proporsi landasan besi berat yang ditanam di atas balok/tunggul kayu kokoh agar meredam hentakan palu.
4. **Triangle Strategy — Encampment Smithy & Octopath Traveler II — Gravell Blacksmith (HD-2D)**
   - Tautan:
     - <https://trianglestrategy.fandom.com/wiki/Encampment>
     - <https://octopathtraveler.fandom.com/wiki/Gravell>
   - Yang diambil: atmosfer bengkel tempa kerja HD-2D — bara hangat terfokus melawan dinding batu berjelaga, percikan halus, serta jalur kerja lega di depan landasan utama.

---

## 3. Konsep & Palet Warna (TEMPAT KERJA — Tanpa Biru, Gading, Burgundi)

Berbeda tegas dari `armory` (benteng biru-abu untuk memajang senjata jadi), `library` (kubah gading klasik), dan `noble_manor` (menara kerucut Gotik burgundi).

| Elemen | Hex | Keterangan |
|---|---|---|
| Hitam jelaga (*soot black*) | `#262424` | Atap berjelaga, besi tempa, noda asap |
| Abu besi (*iron ash*) | `#56534F` | Dinding batu utama & lantai bendera berdebu abu |
| Bata gosong (*scorched brick*) | `#5C3428` | Dasar tungku, wainscot bawah, lengkung api |
| Tembaga / perunggu kusam | `#8C6239` | Pita cerobong, kancing pintu, tepi pelataran *enhance* |
| Kayu ek gelap gosong | `#5E4530` | Balok atap, kusen, tiang kanopi *lean-to* |
| Pintu setengah ek (*Dutch door*) | `#6E4E34` | Kontras hangat terhadap batu abu & bata gosong (bukan oranye) |
| Oranye bara (*ember orange*) | `#E86A1E` | **Hanya di titik api** (bukaan tungku & *hearth* dalam) |

---

## 4. Spesifikasi Eksterior (`5.80 m × 4.40 m`, Puncak Cerobong `5.22 m < 5.62 m`)
Diagram skematik: [`blacksmith_front_elevation_diagram.png`](diagrams/blacksmith_front_elevation_diagram.png)

- **Bangunan Utama Lebar & Rendah**: `x = -2.85..+0.95` (`w = 3.80 m`), eave `2.45 m`, atap pelana berjelaga rendah-miring puncak `3.42 m`, dasar bata gosong, dinding atas batu abu berjelaga, tiang sudut kayu hangus, dan jendela berteralis besi kecil di `x = -2.28`.
- **Cerobong Batu & Bata Gosong Besar**: `x = +1.05..+2.65`, `z = -3.95..-2.15`, meruncing dengan pita pengikat besi hitam, puncak mahkota **`5.22 m < 5.62 m` (`library`)** — terbaca utuh di bawah HUD.
- **Kanopi Miring Terbuka (*Lean-To*) Timur**: `x = +0.55..+2.82`, `z = -2.15..-0.20`, atap miring berjelaga (`2.68 m -> 2.04 m`) ditopang tiang kayu kasar bersiku penyangga, menaungi **bukaan tungku lengkung menyala di fasad** (`x = +1.72, y = 0.65..1.62, z = -2.12`) dengan `LayeredOrganicFlame` + hamparan bara + pelataran batu luar (slot prop Tahap 11B).
- **Pintu Setengah Ek (*Dutch Door*) Standar**:
  - `BuildingStandards.build_standard_door_assembly(self, Vector3(-1.15, 0.14, -1.00), Vector2(1.16, 1.78), door_dutch_oak_mat, wood_charred_mat, stone_step_mat, iron_mat, false)`
  - Tekstur khusus: `door_forge_dutch_oak.png` (`#6E4E34`, belahan tengah horizontal *Dutch door*, palang diagonal bawah, engsel besi tebal, gerendel perunggu).
  - Diterangi **lentera dinding netral-hangat** di `x = -1.96, y = 1.66, z = -0.84` sehingga **cahaya tungku timur tidak mengalahkan pintu**.
- **Konfirmasi Seragam Anchor & Label (Kode = Dokumen = Diagram)**:
  - `DoorAnchor = Vector3(-1.15, 0.14, 0.42)`
  - `ReturnAnchor = Vector3(-1.15, 0.0, 2.05)`
  - **`door_label_y = 2.95 m`**, **`door_label_z = -0.18`** *(berpusat di atas pintu setengah barat, bebas dari daun pintu maupun cerobong timur)*.
- **Anggaran Cahaya Eksterior**: maks. **2 `OmniLight3D`** tanpa bayangan (cahaya pintu netral-hangat + pendar lokal tungku timur).

---

## 5. Spesifikasi Interior (`10.80 m × 8.00 m × 3.05 m` — Tanpa Tangga, Tanpa Karpet)
Diagram skematik: [`blacksmith_floorplan_diagram.png`](diagrams/blacksmith_floorplan_diagram.png)

- **Lantai**: `floor_forge_flagstone.png` (~`0.44–0.56 m` blok *staggered* berdebu abu, nat tipis lembut, tanpa grid hitam tebal) + ambang papan kayu ek hangus berpinggir besi di pintu keluar (`ExitAnchor = (0.0, 0.0, 3.72)`). **Tanpa karpet, tanpa tangga, tanpa penanda debug.**
- **Dinding**: wainscot bawah bata gosong (`0.96 m`) + dinding atas batu abu berjelaga selaras eksterior + tiang & balok kayu hangus berat berikat besi.
- **Tungku Batu & Tudung Asap Besar (Bawaan Kerangka 11A)**: tengah-belakang (`x = -0.55, z = -3.62`, `2.60 × 1.08 m`), tudung asap meruncing ke langit-langit `3.05 m`, hamparan bara menyala, `LayeredOrganicFlame`, bidang cahaya bara aditif halus + **8 partikel percikan naik hemat** (tanpa OmniLight tambahan!).
- **Pelataran Basal Oktagonal (*Enhance Dais*)**: `x = +1.15, z = +0.25`, `r = 0.88 m, h = 0.10 m` berbingkai paku tembaga — disiapkan untuk **Landasan Enhance Khusus Berukir Rune (Tahap 11B)** tepat di depan Borin (`NPCAnchor = (+1.15, 0.0, -0.75)`).
- **Ventilasi Besi Samping**: 2 ventilasi barat + 2 timur dengan berkas cahaya bulan aditif lembut bergradien agar kedua dinding samping tetap terbaca.
- **Anggaran Cahaya Interior**: maks. **3 `OmniLight3D`** tanpa bayangan (`L1` api tungku, `L2` lantai kerja tengah/dais, `L3` dinding & lantai kerja barat). Lorong kerja **`>= 1.50 m`**.
- **Interaksi Enhance**: `mode = &"enhance"` pada `BUILDING_DEFS[&"blacksmith"]` tetap utuh membuka `KingdomShopModal`.

---

## 6. Daftar Prop Unik & Sprite Tahap 11B (0% Pakai Ulang `library`, `noble_manor`, `armory`)
1. `borin_blacksmith.png` (`128×64`, 2-frame) — celemek kulit tebal bernoda jelaga, lengan berotot, sarung tangan kulit berat, membawa palu tempa besar.
2. `sign_forge_anvil.png` — papan nama besi berbentuk landasan.
3. `prop_forge_horseshoes.png` — untaian tapal kuda dinding.
4. `prop_forge_outdoor_anvil.png` — landasan luar di bawah kanopi *lean-to*.
5. `prop_forge_water_barrel.png` — tong air kayu berikat besi (luar).
6. `prop_forge_coal_heap.png` — tumpukan arang hitam & sekop.
7. `prop_forge_bellows.png` — pengembus udara (*bellows*) kulit & kayu besar.
8. `prop_forge_slack_tub.png` — bak celup air kayu/batu berisikan air gelap & uap.
9. `prop_forge_grindstone.png` — batu asah roda engkol.
10. `prop_forge_tool_rack.png` — dinding perkakas (penjepit, palu, pahat).
11. `prop_forge_ingot_stacks.png` — tumpukan ingot besi & perunggu.
12. `prop_forge_anvil_work.png` — landasan tempa standar di atas tunggul kayu.
13. `prop_forge_enhance_anvil.png` — **landasan *enhance* khusus (besar, berukir rune, bercahaya tembaga-emas)**.
14. `prop_forge_quench_tongs.png` & `prop_forge_scrap_crate.png` — ember penjepit & peti potongan besi.

---

## 7. Diagram Skematik Spesifikasi
- Tampak Depan: [`docs/diagrams/blacksmith_front_elevation_diagram.png`](diagrams/blacksmith_front_elevation_diagram.png)
- Denah Interior: [`docs/diagrams/blacksmith_floorplan_diagram.png`](diagrams/blacksmith_floorplan_diagram.png)
