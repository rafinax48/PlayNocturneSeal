# Papan Referensi & Spesifikasi Teknis — Tahap 12: The Moonlit Tankard (`tavern`)

> [!IMPORTANT]
> **Status**: Langkah 1 (referensi web, spesifikasi, diagram skematik, target kepadatan prop per zona) dan Langkah 2 (kerangka eksterior & interior saja, **tanpa prop** dan **tanpa sprite khusus Bram**).
> Tidak ada gambar web yang diunduh ke `assets/`, dan tidak ada satu bangunan/game tertentu yang ditiru secara langsung.
> Prop interior/eksterior serta sprite `innkeeper_bram.png` menunggu persetujuan Tahap 12A sebelum lanjut ke Tahap 12B.

---

## 1. Informasi Kavling & Persona (Data Proyek Aktual)

| Atribut | Nilai di Proyek | Sumber |
|---|---|---|
| `building_id` | `tavern` *(menggantikan placeholder lama kayu-plester ber-awning merah-putih tepat di kiri `blacksmith`)* | [`kingdom_lobby_3d_builder.gd`](../stages/kingdom_lobby_3d_builder.gd) |
| Nama & Peran | `The Moonlit Tankard` — Tavern & Inn · Bram | [`kingdom_lobby_3d_builder.gd`](../stages/kingdom_lobby_3d_builder.gd) |
| Posisi Kota | `x = -20.6, y = 0.0 (UPPER_Y), z_front = -12.6, door_z = -11.8, return_z = -10.5` | [`kingdom_lobby_3d_builder.gd`](../stages/kingdom_lobby_3d_builder.gd) |
| Ukuran Kavling | **`5.80 m (L) × 4.40 m (D)`** *(batas tinggi wajib **`< 5.62 m`** milik `library` → puncak cerobong **`5.28 m`**)* | [`kingdom_lobby_3d_builder.gd`](../stages/kingdom_lobby_3d_builder.gd) |
| Tetangga Kiri / Kanan | Pohon malam barat (`x = -25.8`) / Lampu jalan (`x = -17.0`) & `blacksmith` (`x = -13.4`) | [`kingdom_lobby_3d_builder.gd`](../stages/kingdom_lobby_3d_builder.gd) |
| NPC & Fungsi | **Bram** (`Innkeeper`), `mode = &"dialogue"`, `dialogue_id = "tavern_keeper"` (`DialogueBox`) | [`building_interior.gd`](../stages/building_interior.gd) & [`kingdom_npcs.json`](../data/dialogue/kingdom_npcs.json) |
| Sprite Saat Ini | `&"blacksmith"` *(placeholder; sprite khusus `innkeeper_bram.png` proporsi Kuroha dibuat di Tahap 12B)* | [`building_interior.gd`](../stages/building_interior.gd) |

---

## 2. Papan Referensi Web (Tautan Kanonis — Tanpa Mengunduh Gambar)

1. **Jettying & Timber Framing (Wikipedia)**
   - Tautan:
     - <https://en.wikipedia.org/wiki/Jettying>
     - <https://en.wikipedia.org/wiki/Timber_framing>
   - Yang diambil: teknik lantai dua menjorok (*jetty overhang*) yang ditopang balok *bressummer* & konsol kayu (*corbel brackets*), rangka balok miring asimetris, serta dinding bawah batu/plester terlindung dari hujan.
2. **Coaching Inn & Galleried Inn (Wikipedia)**
   - Tautan:
     - <https://en.wikipedia.org/wiki/Coaching_inn>
     - <https://en.wikipedia.org/wiki/The_George_Inn,_Southwark>
   - Yang diambil: tata ruang penginapan dua tingkat dengan galeri kamar di sisi samping (bukan mezanin belakang), perapian *inglenook* batu besar, serta papan nama penginapan menggantung besar di siku besi tempa.
3. **HD-2D Tavern Diorama Atmosphere (Octopath Traveler I & II)**
   - Tautan:
     - <https://octopathtraveler.fandom.com/wiki/Tavern>
   - Yang diambil: kontras cahaya lentera hangat dan api perapian melawan kayu ek gelap, pemisahan zona intim (bar, bilik makan, panggung kecil, galeri kamar) agar ruang terasa hidup dan tidak seperti aula kosong.

---

## 3. Konsep & Palet Warna (BERBEDA dari Library, Manor, Blacksmith, Armory)

Menghindari: gading+hijau `library`, burgundi+emas `noble_manor`, jelaga+oranye `blacksmith`, biru `armory`.

| Elemen | Hex | Keterangan |
|---|---|---|
| Plester kusam hangat (*dimmed warm plaster*) | `#8A7C6A` | Diredupkan tegas agar **tidak silau putih/gading** di kota malam |
| Balok ek gelap (*dark oak timber*) | `#3D2E22` | Rangka *half-timber*, balok *jetty*, konsol, tiang, balustrade |
| Pintu ganda ek hangat (*warm medium oak*) | `#7B5434` | Papan lebar ganda + kaca bulan sabit (kontras jelas dari dinding) |
| Kusen & daun jendela hijau-teal kusam | `#3E625C` | Ciri khas *Moonlit Tankard* (jendela, daun penutup, aksen bilik) |
| Aksen kuning bulan (*moon yellow*) | `#E6C25A` | Pendar jendela bulan sabit, aksen papan nama, pendar lentera hangat |
| Atap sirap cedar gelap (*aged cedar*) | `#4A3A30` | Cokelat kayu tua gelap (bukan jelaga hitam maupun slate biru) |
| Fondasi & perapian batu kali hangat | `#5A534A` | Skala `~0.50 m` per blok, nat tipis lembut tanpa grid hitam tebal |

---

## 4. Spesifikasi Eksterior (`5.80 m × 4.40 m`, Puncak Cerobong `5.28 m < 5.62 m`)
Diagram skematik: [`tavern_front_elevation_diagram.png`](diagrams/tavern_front_elevation_diagram.png)

- **Lantai 1 (Dasar, `y = 0.00..2.22 m`)**: mundur sedikit (`z = -4.25..-1.25`, `w = 5.40 m`), fondasi batu kali (`0.00..0.52 m`), dinding plester kusam hangat berbalok ek gelap, dan **teras kayu kecil timur** (`x = +0.55..+2.72, z = -1.25..-0.22`) berpagar rendah (slot bangku & tong Tahap 12B).
- **Lantai 2 Menjorok (*Jetty*, `y = 2.22..3.76 m`)**: menjorok ke depan `+0.46 m` (`z = -4.25..-0.79`, `w = 5.72 m`) ditopang balok *bressummer* & 6 konsol kayu ek gelap, rangka *half-timber* asimetris (plester bertekstur aus), serta **3 jendela berdaun hijau-teal kusam** (`x = -1.98`, `+0.58`, `+2.02`) dengan pendar kuning bulan bervariasi.
- **Atap Pelana Besar (`y = 3.74..4.95 m`)**: atap pelana curam bersirap cedar gelap, lis atap kayu ek (*bargeboards*), puncak **`4.95 m`**.
- **Cerobong Berasap Timur (`x = +2.15, z = -3.45`, puncak `5.28 m < 5.62 m`)**: cerobong batu/bata tua meruncing + 2 pot tanah liat + **6 kepulan asap naik hemat** di `_process` (tanpa OmniLight tambahan).
- **Siku Besi Papan Nama Besar (`x = -2.62, y = 2.68, z = -0.35`)**: kerangka besi tempa menjorok di sudut barat lantai dua (slot papan nama besar **Tankard + Bulan Sabit** di Tahap 12B).
- **Pintu Ganda Papan Lebar + Jendela Bulan Sabit (`BuildingStandards.build_standard_door_assembly`)**:
  - Posisi `Vector3(-0.78, 0.14, -1.22)`, ukuran `Vector2(1.36, 1.82)`, `double_leaf = true`, tekstur `door_tavern_moon_oak.png` (`#7B5434` ek cokelat sedang hangat + dua kaca bulan sabit kuning bulan).
  - Didampingi lentera dinding besi tempa (`LayeredOrganicFlame`) di `(-1.66, 1.64, -1.04)` dan undakan batu.
- **Konfirmasi Seragam Anchor & Label (Kode = Dokumen = Diagram)**:
  - `DoorAnchor = Vector3(-0.78, 0.14, 0.42)`
  - `ReturnAnchor = Vector3(-0.78, 0.0, 2.05)`
  - **`door_label_y = 2.52 m`**, **`door_label_z = -0.15`** *(tepat di bidang fasia balok jetty di atas pintu ganda — bebas dari daun pintu, siku papan nama barat, jendela timur, dan cerobong)*.
- **Anggaran Cahaya Eksterior**: maks. **2 `OmniLight3D`** tanpa bayangan (isi pintu ek hangat-netral + pendar lembut teras/jendela timur).

---

## 5. Spesifikasi Interior Non-Persegi (`11.20 m × 8.20 m × 3.25 m` — 5 Zona Tegas + Target Kepadatan 12B)
Diagram skematik: [`tavern_floorplan_diagram.png`](diagrams/tavern_floorplan_diagram.png)

Bukan aula persegi kosong: bentuk ruang dipecah tegas lewat dinding penyekat bilik barat, konter bar berbentuk **L**, panggung sudut berperapian, penyekat pintu masuk selatan, serta **galeri penginapan lantai dua di sisi TIMUR** (bukan mezanin belakang ala `library`). Seluruh lorong jalan **≥ 1.60 m** (memenuhi syarat `≥ 1.50 m`).

| Zona | Lokasi & Struktur Kerangka (Tahap 12A) | Target Kepadatan Prop (Tahap 12B) |
|---|---|---|
| **1. Area Bar Berbentuk L** | Barat laut (`x = -5.40..-0.95, z = -3.95..-1.55`), konter ek gelap berbentuk **L** + ceruk rak tong/botol dinding belakang, lantai batu *taproom*. **Bram** berdiri di balik bar (`NPCAnchor = (-2.65, 0.0, -2.55)`). | **6 prop**: rak tong bir belakang bar, rak botol & gelas, 3 bangku bar tinggi, nampan tankard & teko, papan menu kapur, dekal noda bir lantai. |
| **2. Ceruk Bilik Makan (*Booths*)** | Dinding barat selatan (`x = -5.60..-3.85, z = +0.45..+3.75`), **3 dinding sayap penyekat** plester-kayu + aksen *teal* kusam membentuk 2 bilik intim selebar `1.55 m`. | **6 prop**: 2 set meja + bangku bilik proporsional terhadap Kuroha, 2 gugus lilin meja, 2 lentera dinding bilik. |
| **3. Panggung Penyanyi & Perapian *Inglenook*** | Sudut utara-tengah (`x = -0.25..+2.55, z = -3.95..-1.55`), panggung papan ek naik `+0.22 m` berlis kuning bulan + **perapian batu *inglenook*** berapi (`LayeredOrganicFlame` + percikan hemat). | **5 prop**: bangku penyanyi & penyangga kecapi/lute, keranjang kayu bakar, kuali sup gantung perapian, panji *Moonlit Tankard*, permadani hangat kecil depan perapian. |
| **4. Galeri Lantai 2 Sisi Timur (Dekoratif)** | Sepanjang **dinding timur** (`x = +3.75..+5.60, z = -3.95..+3.10`, tinggi `y = 2.02 m`), balustrade kayu, **2 pintu kamar tamu** lengkung ek bernomor kuningan (`I` & `II`), tangga kayu sisi timur-selatan diblokir (`add_nonwalkable_stair_blocker`) lengkap dengan pegangan, plus ceruk bawah galeri. | **4 prop**: rak gentong bir bawah galeri, meja buku tamu penginapan, 2 lentera dinding galeri atas, peti bagasi petualang. |
| **5. Area Makan Tengah & Penyekat Pintu Masuk** | Tengah-selatan (`x = -2.15..+2.85, z = -0.80..+3.85`), penyekat kayu-plester pintu masuk (`x = +1.45..+2.95, z = +2.65, h = 1.18 m`), ambang papan ek pintu keluar (`ExitAnchor = (0.0, 0.0, 3.82)`). | **5 prop**: 2 meja makan kayu berat + kursi/bangku penuh piring & tankard (tinggi `0.85–1.05 m` setara pinggang/dada Kuroha), lampu gantung besi (bebas kamera), keset lusuh pintu masuk. |
| **Eksterior (Teras & Fasad)** | Teras timur rendah + siku besi papan nama barat + dinding plester kusam. | **4 prop + 1 sprite**: papan nama besar Tankard+Bulan Sabit, bangku teras, tumpukan tong bir teras, lentera gantung teras + **`innkeeper_bram.png`** (proporsi Kuroha). |

- **Anggaran Cahaya Interior**: maks. **3 `OmniLight3D`** tanpa bayangan (`L1` api perapian & panggung, `L2` bar L & area makan tengah, `L3` bilik barat & dinding kiri) + berkas cahaya aditif lembut di jendela barat & timur.
- **Fungsi Tavern/Inn**: `dialogue_id = "tavern_keeper"` pada `DialogueBox` tetap utuh dan terverifikasi.

---

## 6. Daftar Aset Tekstur Tahap 12A (Dicatat di `TODO.md` → `TAHAP GANTI ASET NANO BANANA`)
1. `assets/buildings/textures/plaster_tavern_warm_muted.png` (`64×64`, plester kusam hangat bertekstur retak halus & noda aus)
2. `assets/buildings/textures/stone_tavern_hearth_cobble.png` (`64×64`, batu kali hangat `~0.50 m` bernat tipis lembut)
3. `assets/buildings/textures/roof_tavern_cedar_shingle.png` (`64×64`, sirap kayu cedar gelap tua berlumut tipis)
4. `assets/buildings/textures/wood_tavern_oak_dark.png` (`64×64`, balok ek gelap tua bertekstur serat)
5. `assets/buildings/textures/floor_tavern_oak_planks.png` (`64×64`, papan lantai ek kedai lebar aus)
6. `assets/buildings/textures/door_tavern_moon_oak.png` (`64×64`, pintu ganda papan lebar ek hangat + kaca bulan sabit)

---

## 7. Diagram Skematik Spesifikasi
- Tampak Depan: [`docs/diagrams/tavern_front_elevation_diagram.png`](diagrams/tavern_front_elevation_diagram.png)
- Denah Interior: [`docs/diagrams/tavern_floorplan_diagram.png`](diagrams/tavern_floorplan_diagram.png)
