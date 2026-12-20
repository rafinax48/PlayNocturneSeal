# Papan Referensi & Spesifikasi Teknis — Tahap 10: Rumah Bangsawan (`noble_manor`)

> [!IMPORTANT]
> **Status**: Langkah 1 (referensi web, spesifikasi, diagram skematik) dan Langkah 2 (kerangka eksterior & interior saja, **tanpa prop** dan **tanpa sprite khusus Lord Valerian**).
> Tidak ada gambar web yang diunduh ke `assets/`, dan tidak ada satu bangunan atau game tertentu yang ditiru secara langsung.
> Prop interior dan sprite `lord_valerian.png` menunggu persetujuan Tahap 10A sebelum lanjut ke Tahap 10B.

---

## 1. Informasi Kavling & Persona (Data Proyek Aktual)

| Atribut | Nilai di Proyek | Sumber |
|---|---|---|
| `building_id` | `noble_manor` | [`kingdom_lobby_3d_builder.gd`](../stages/kingdom_lobby_3d_builder.gd) |
| Nama & Peran | `Noble Manor House` — Rumah Bangsawan | [`kingdom_lobby_3d_builder.gd`](../stages/kingdom_lobby_3d_builder.gd) |
| Posisi Kota | `x = -6.2, y = 0.0 (UPPER_Y), z_front = -12.6, door_z = -11.8, return_z = -10.5` | [`kingdom_lobby_3d_builder.gd`](../stages/kingdom_lobby_3d_builder.gd) |
| Ukuran Kavling | **`6.00 m (L) × 4.50 m (D)`** *(batas tinggi wajib **`< 5.62 m`** milik `library` → target **`5.44 m`**)* | [`kingdom_lobby_3d_builder.gd`](../stages/kingdom_lobby_3d_builder.gd) |
| Tetangga Kiri / Kanan | `blacksmith` (`x = -13.4`), lampu jalan (`x = -9.8`), `SidewalkPatronA` (`x = -9.4`) / jalan utama Gerbang Dungeon (`x = 0.0`) | [`kingdom_lobby_3d_builder.gd`](../stages/kingdom_lobby_3d_builder.gd) |
| NPC & Dialogue ID | **Lord Valerian** (`Royal Nobleman`), `dialogue_id = "noble_lord"` | [`kingdom_npcs.json`](../data/dialogue/kingdom_npcs.json) |
| Sprite Saat Ini | `&"guildmaster"` *(placeholder; sprite khusus `lord_valerian.png` dibuat pada Tahap 10B)* | [`building_interior.gd`](../stages/building_interior.gd) |

---

## 2. Papan Referensi Web (Tautan Kanonis — Tanpa Mengunduh Gambar)

### A. Eksterior — Manor Gotik / Tudor-Gotik / Château Kecil
1. **Strawberry Hill House (Twickenham, London)**
   - Tautan: <https://en.wikipedia.org/wiki/Strawberry_Hill_House>
   - Yang diambil: massa bangunan Gotik Revival asimetris, menara sudut melingkar dengan atap kerucut, dan lengkung runcing (*pointed Gothic arch*) yang kontras dari bangunan klasik.
2. **Knightshayes Court (Devon, Inggris)**
   - Tautan: <https://en.wikipedia.org/wiki/Knightshayes_Court>
   - Yang diambil: batu gelap hangat, atap *slate* curam bertumpuk, cerobong tinggi berkelompok, serta gagasan aula utama berpanel kayu gelap dan galeri potret keluarga.
3. **Haddon Hall (Derbyshire, Inggris)**
   - Tautan: <https://en.wikipedia.org/wiki/Haddon_Hall>
   - Yang diambil: proporsi Tudor-Gotik autentik, jendela *bay* bermullion kaca timah yang menjorok keluar, panel kayu *linenfold*, dan perapian batu besar.
4. **Château de Troussay & Château de Langeais (Lembah Loire, Prancis)**
   - Tautan:
     - <https://en.wikipedia.org/wiki/Château_de_Troussay>
     - <https://en.wikipedia.org/wiki/Château_de_Langeais>
   - Yang diambil: skala *manoir* kecil Prancis dengan *tourelle* sudut kerucut (*poivrière*) dan cerobong batu menjulang yang memecah siluet atap.

### B. Referensi HD-2D Aristokratik
5. **Octopath Traveler — Ravus Manor**
   - Tautan: <https://octopathtraveler.fandom.com/wiki/Ravus_Manor>
   - Yang diambil: atmosfer bangsawan gelap bermaterial batu-eboni-burgundi dengan pencahayaan lilin hangat terarah dan keterbacaan jalur lantai.
6. **Triangle Strategy — House Wolffort**
   - Tautan: <https://trianglestrategy.fandom.com/wiki/House_Wolffort>
   - Yang diambil: potongan *cutaway* aula bangsawan — tangga besar dekoratif di belakang, karpet burgundi memanjang, dinding berpanel gelap dengan kontras tokoh yang jelas.

---

## 3. Arah Desain & Perbedaan Tegas dari `library` & `guild_hall`
- **Dilarang**: serambi pilar klasik, pedimen segitiga, atau kubah (identitas `library`), serta gable kembar rangka kayu plester krem (identitas `guild_hall`).
- **Siluet Asimetris 3 Massa**:
  1. **Sayap Barat Lebih Tinggi (Gable Gotik)**: `x = -2.85..+0.45` (`w = 3.30 m`), eave `3.42 m`, atap *slate* curam `~50°` puncak **`4.82 m`**, **jendela *bay* 3 sisi** menjorok di lantai dasar (`x = -1.78`), **balkon besi kecil** bertopang *corbel* di lantai atas (`x = -1.78, y = 2.12 m`), serta **cerobong batu Gotik tinggi berkelompok** (`x = -2.35`, puncak **`5.08 m`**).
  2. **Sayap Masuk Tengah-Timur (Lebih Rendah & Mundur)**: `x = -0.55..+1.75`, eave `3.10 m`, atap *slate* curam puncak `4.12 m`, menaungi **pintu ganda Gotik lengkung runcing** hitam-kemerahan (`#34191D`) di `x = +0.20, y = 0.24, z = -0.96`.
  3. **Menara Sudut Timur Kerucut (*Tourelle*)**: `x = +2.10, z = -1.75`, `r = 0.84 m`, batu gelap dengan celah *lancet* sempit, cornice *corbel* `y = 3.68 m`, atap kerucut *slate* curam (`y = 3.68..5.28 m`), finial besi tempa **`5.44 m < 5.62 m` (`library`)**!
- **Halaman Depan Berpagar Besi & Gerbang Kecil** (`z = +0.44`):
  - Pagar besi tombak hitam di atas *curb* batu rendah: kiri (`x = -2.85..-0.68`) dan kanan (`x = +1.08..+2.85`).
  - 2 pilar batu gerbang (`x = -0.68, +1.08`) dengan lentera besi `LayeredOrganicFlame`.
  - Daun gerbang besi kecil terbuka **asimetris (`78°` kiri / `66°` kanan)** sehingga jalur & pandangan ke pintu utama selebar `1.76 m` bersih tanpa halangan!

---

## 4. Spesifikasi Eksterior & Pintu Standar
Diagram skematik: [`manor_front_elevation_diagram.png`](diagrams/manor_front_elevation_diagram.png)

- **Pintu**: `BuildingStandards.build_standard_door_assembly(self, Vector3(0.20, 0.24, -0.96), Vector2(1.18, 1.80), door_gothic_mat, stone_trim_mat, step_mat, iron_mat, true)`
  - Tekstur khusus: `door_manor_gothic_ebony.png` (**hitam kemerahan Gotik `#34191D`**, rusuk tracery besi, pegangan kuningan pudar — **tidak oranye**!).
  - Bingkai batu **lengkung runcing Gotik** (*pointed hood molding*) + tympanum *tracery* batu + relief tameng kecil batu Valerian di atas lengkung.
- **Anchor & Label**:
  - `DoorAnchor = Vector3(0.20, 0.14, 0.56)`
  - `ReturnAnchor = Vector3(0.20, 0.0, 2.10)`
  - Label pintu: `door_label_y = 3.55, door_label_z = -0.35` *(dikonfirmasi seragam di kode, laporan, dan diagram — di atas lengkung runcing, tidak menutupi daun pintu, balkon, spanduk, maupun tameng batu)*.
- **Anggaran Cahaya Eksterior**: maks. **2 `OmniLight3D`** tanpa bayangan (`shadow_enabled = false`) — 1 di ceruk teras pintu, 1 di ambang gerbang depan.

---

## 5. Spesifikasi Interior (`11.00 m × 8.20 m × 3.10 m`)
Diagram skematik: [`manor_floorplan_diagram.png`](diagrams/manor_floorplan_diagram.png)

- **Ukuran bersih**: `HALF_W = 5.50`, `HALF_D = 4.10`, `WALL_H = 3.10 m`.
- **Dinding selatan**: potongan rendah `0.44 m` dengan bukaan pintu keluar `2.00 m` (`ExitAnchor = Vector3(0.0, 0.0, 3.82)`).
- **Lantai & Karpet**:
  - `floor_manor_stone_dark.png`: blok batu *staggered* `~0.44–0.56 m`, nat tipis lembut, variasi nada batu arang-hangat (tanpa grid hitam tebal).
  - `carpet_manor_burgundy.png`: burgundi anggur gelap teredam (`#461B24`, `32 px/m`), membentang utuh dari pintu keluar (`z = +3.86`) hingga pelataran perapian depan (`z = -3.15`) tanpa menggantung.
- **Panel & Dinding**: wainscot kayu eboni *linenfold* `0.98 m` + dinding atas batu gelap hangat selaras eksterior (bukan olive keruh).
- **Elemen Bawaan Kerangka (Tahap 10A)**:
  - **Perapian Gotik Besar** di barat-utara (`x = -1.65, z = -3.86`): bingkai lengkung runcing batu, mantel eboni berukir, tungku jelaga, api aktif `LayeredOrganicFlame` (tanpa OmniLight tambahan).
  - **Tangga Besar Dekoratif** di timur-utara (`x = +1.65..+5.25, z = -4.05..-2.35`): menuju bordes belakang (`y = 1.92 m, z = -4.10..-2.85`), dilengkapi *riser* eboni, strip karpet burgundi, baluster, *handrail* miring, tiang *newel* emas pudar, **diblokir di `y = 0.0` via `BuildingStandards.add_nonwalkable_stair_blocker`**.
  - **Ceruk Jendela *Bay* Timur** (`x = +5.50, z = +1.55`) membingkai sudut ruang kerja Lord Valerian (`NPCAnchor = Vector3(2.45, 0.0, 1.85)`).
  - **2 Jendela Lancet Gotik Barat** (`x = -5.50, z = -1.55` & `+1.25`).
- **Anggaran Cahaya Interior**: maks. **3 `OmniLight3D`** tanpa bayangan (cahaya hangat perapian, tengah aula, sudut ruang kerja/pintu masuk).
- **Lorong**: semua jalur jalan utama **`>= 1.90 m`** (`>= 1.50 m`).

---

## 6. Palet Warna (Bebas Gading & Bebas Hijau)

| Elemen | Hex | Keterangan |
|---|---|---|
| Batu gelap hangat (dinding) | `#524B47` | Arang-cokelat hangat, selaras luar-dalam |
| Kayu eboni / *linenfold* | `#2E2320` | Panel, kusen, baluster, rangka |
| Atap *slate* curam | `#2D323D` | Grafit-biru gelap berlumut tipis |
| Karpet burgundi anggur | `#461B24` | Gelap, saturasi teredam (bukan merah neon) |
| Pintu Gotik hitam-kemerahan | `#34191D` | Kontras lembut terhadap batu hangat, bukan oranye |
| Emas pudar (*tarnished gold*) | `#9C8248` | Pegangan, bingkai potret, *finial* |
| Besi tempa (*wrought iron*) | `#1F2127` | Pagar, gerbang, lampu gantung |

---

## 7. Daftar Prop Unik & Sprite Tahap 10B (0% Pakai Ulang Prop `library`)
1. `lord_valerian.png` (`128×64`, 2-frame) — bangsawan Gotik berjubah kerah tinggi burgundi-eboni, rambut perak disisir rapi, tongkat kepala gagak/emas pudar, medali dada (berbeda tegas dari `guildmaster`, `knight_rowan`, dan semua NPC lain).
2. `prop_manor_dining_table.png` / mesh meja makan panjang eboni dengan taplak burgundi tipis.
3. `prop_manor_highback_chair.png` — kursi makan sandaran tinggi Gotik berlapis beludru burgundi.
4. `prop_manor_portrait_tall.png` & `prop_manor_portrait_pair.png` — galeri potret leluhur berbingkai emas pudar.
5. `prop_manor_chandelier.png` — lampu gantung besi tempa melingkar bertingkat lilin.
6. `prop_manor_study_desk.png` — meja tulis kecil Lord Valerian (perkamen surat bersegel lilin merah).
7. `prop_manor_armchair.png` — kursi berlengan kulit burgundi tua untuk ruang kerja.
8. `prop_manor_candelabra.png` — tempat lilin berdiri tinggi kuningan pudar.
9. `prop_manor_tapestry_crest.png` — permadani dinding berlambang keluarga Valerian.
10. `prop_manor_armor_plinth.png` — zirah hias perak kusam milik bangsawan (opsional sudut tangga).
11. `prop_manor_sideboard.png` — lemari bufet rendah berisi piala perak & guci anggur.
12. `prop_manor_table_setting.png` — piring perak, piala, dan tempat lilin kecil untuk meja makan.
13. `prop_manor_coat_stand.png` / `prop_manor_umbrella_urn.png` — aksen dekat pintu masuk agar tidak simetris.

---

## 8. Diagram Skematik Spesifikasi
- Tampak Depan: [`docs/diagrams/manor_front_elevation_diagram.png`](diagrams/manor_front_elevation_diagram.png)
- Denah Interior: [`docs/diagrams/manor_floorplan_diagram.png`](diagrams/manor_floorplan_diagram.png)
