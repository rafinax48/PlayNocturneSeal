# Papan Referensi & Spesifikasi Teknis — Tahap 9: Arsip Kerajaan (`library`)

> [!IMPORTANT]
> **Status**: Spesifikasi **disetujui dengan penyesuaian #1–#6**. **Tahap 9A (Kerangka / Shell saja, tanpa prop & tanpa sprite khusus Aurelia)** sedang dibangun pada `scenes/buildings/library/`.
> Tidak ada gambar web yang diunduh ke `assets/`. Prop, rak pendek separuh depan aula, dan sprite Aurelia menunggu persetujuan Tahap 9A sebelum masuk ke Tahap 9B.

### Penyesuaian yang Disetujui (dari Review Spesifikasi)
1. **Fasad berkedalaman**: serambi 4 pilar beralur menjorok `0.68 m` di depan dinding utama (`z = -0.44` vs `-1.12`), entablature ber-dentil, dan pedimen segitiga lebih tinggi (`0.90 m`) dengan lis miring menonjol serta relief 3D batu buku terbuka.
2. **Tangga depan lebih lebar**: 5 anak tangga batu (`2.76 m` lebar, anak tangga terbawah `2.94 m`) diapit dinding pipi bertingkat dan 2 lentera besi `LayeredOrganicFlame`.
3. **Warna gading aman malam**: tint dinding `Color(0.74, 0.72, 0.68)` / pilar `Color(0.80, 0.77, 0.72)`, `metallic_specular = 0.0`, `emission_enabled = false` agar bebas silau putih (pelajaran `cottage_se`).
4. **Kalibrasi tinggi `5.78 m`** (dari batas kavling `6.50 m`): proyeksi `HD2DCamera3D` (`fov = 28`, `camera_offset = (0, 8.8, 19.8)`) memotong puncak `6.48 m` di tepi atas layar (`ndc_y = +1.03`), sehingga puncak finial dikalibrasi menjadi **`5.78 m`** agar kubah + kupola utuh di bawah HUD dan tetap lebih tinggi dari `guild_hall` (`5.12 m`) maupun `market_hall` (`3.68 m`).
5. **Separuh depan aula (Tahap 9B)**: tidak dibiarkan kosong — rencanakan 2 zona lemari katalog / rak buku pendek (`h <= 1.05 m`) di sisi depan (`x = ±3.6, z = +2.1`, garis pandang kamera tetap terbuka).
6. **Daftar Nano Banana**: sprite Aurelia dan prop buatan skrip di Tahap 9B dicatat pada `TODO.md` bagian `TAHAP GANTI ASET NANO BANANA`.

---

## 1. Informasi Kavling & Persona (Data Proyek Aktual)

| Atribut | Nilai di Proyek | Sumber |
|---|---|---|
| `building_id` | `library` | [`kingdom_lobby_3d_builder.gd`](../stages/kingdom_lobby_3d_builder.gd) |
| Nama & Peran | `Royal Library` — Arsip Kerajaan | [`kingdom_lobby_3d_builder.gd`](../stages/kingdom_lobby_3d_builder.gd) |
| Posisi Kota | `x = 13.4, y = 0.0 (UPPER_Y), z_front = -12.6, door_z = -11.8, return_z = -10.5` | [`kingdom_lobby_3d_builder.gd`](../stages/kingdom_lobby_3d_builder.gd) |
| Ukuran Kavling | **`5.80 m (L) × 4.40 m (D)`, tinggi maks `6.50 m`** | [`kingdom_lobby_3d_builder.gd`](../stages/kingdom_lobby_3d_builder.gd) |
| Tetangga Kiri / Kanan | `guild_hall` (`x = 6.2`) / `market_hall` (`x = 20.6`) | [`kingdom_lobby_3d_builder.gd`](../stages/kingdom_lobby_3d_builder.gd) |
| NPC & Dialogue ID | **Aurelia** (`Royal Librarian`), `dialogue_id = "librarian"` | [`kingdom_npcs.json`](../data/dialogue/kingdom_npcs.json) |
| Sprite Saat Ini | `&"alchemist"` *(placeholder; sprite khusus Aurelia direncanakan saat fase aset)* | [`building_interior.gd`](../stages/building_interior.gd) |
| Aturan Khusus Lantai 2 | Termasuk `DECORATIVE_SECOND_FLOOR_IDS` (`[&"library", &"tavern"]`) — **dekoratif di belakang, tidak bisa dinaiki** | [`building_standards.gd`](../scenes/buildings/_shared/building_standards.gd) |

---

## 2. Papan Referensi Web (Tautan Kanonis — Tanpa Mengunduh Gambar)

Seluruh referensi dipelajari **hanya** untuk proporsi, ritme struktur, dan keterbacaan visual. Tidak ada satu bangunan atau game tertentu yang ditiru secara langsung, dan **tidak ada berkas gambar yang diunduh ke `assets/`**.

### A. Arsitektur Eksterior — Perpustakaan Klasik Berpilar & Berkubah

1. **Low Memorial Library (Columbia University)**
   - Tautan: <https://en.wikipedia.org/wiki/Low_Memorial_Library>
   - Yang diambil: tangga batu lebar bertingkat di depan serambi (*portico*) yang menjorok maju, proporsi pilar tinggi yang membingkai pintu utama, serta kubah batu sentral yang menjadi penanda siluet utama dari kejauhan.
   - Penyesuaian proyek: tinggi total dipadatkan agar pas di `6.48 m <= 6.50 m`, tangga disederhanakan menjadi 3 anak tangga (`0.30 m` kenaikan) agar muat dalam kedalaman `4.40 m`.

2. **Radcliffe Camera (Oxford University)**
   - Tautan: <https://en.wikipedia.org/wiki/Radcliffe_Camera>
   - Yang diambil: drum batu gading (*ashlar ivory*) yang mendukung kubah tembaga/perunggu patina, ritme pilaster/kolom pengapit celah jendela, serta lanterna/kupola kecil di puncak kubah.
   - Penyesuaian proyek: bentuk utama tetap persegi klasik (bukan silinder penuh) agar cocok dengan deretan kavling kota, tetapi bagian atas memakai drum bundar + kubah berusuk.

3. **Thomas Jefferson Building (Library of Congress)**
   - Tautan: <https://en.wikipedia.org/wiki/Thomas_Jefferson_Building>
   - Yang diambil: jendela kaca lengkung tinggi (*arched leaded windows*) yang mengapit pintu masuk serta pedimen segitiga klasik tempat lambang pengetahuan/buku ditempatkan.
   - Penyesuaian proyek: lambang di pedimen berupa **buku terbuka & gulungan** — berbeda tegas dari pedang silang Guild Hall maupun landasan + kapak Armory.

### B. Arsitektur Interior — Aula Arsip Bertingkat, Rak Menjulang & Tangga Geser

4. **George Peabody Library (Baltimore)**
   - Tautan: <https://en.wikipedia.org/wiki/George_Peabody_Library>
   - Yang diambil: konsep atrium simetris bertingkat dengan galeri balkon yang menampilkan tumpukan rak buku menjulang ke langit-langit.
   - Penyesuaian proyek: balkon lantai 2 ditempatkan **hanya di dinding utara/belakang** sesuai `DECORATIVE_SECOND_FLOOR_IDS` agar tidak pernah menutupi karakter dari kamera depan.

5. **The Old Library / Long Room (Trinity College Dublin)**
   - Tautan: <https://en.wikipedia.org/wiki/The_Old_Library,_Trinity_College_Dublin>
   - Yang diambil: kontras warna kayu ek gelap (*dark oak*) dari lantai ke langit-langit melawan punggung buku berwarna redup, irama galeri atas, serta tangga kayu geser/sandar untuk rak tinggi.
   - Penyesuaian proyek: skala rak depan dibatasi dan dihentikan di `z <= +1.05` sehingga sisi selatan kamera cutaway tetap terbuka lega.

### C. Meja Baca Panjang & Lampu Hijau

6. **Boston Public Library — Bates Hall**
   - Tautan: <https://en.wikipedia.org/wiki/Boston_Central_Library#Bates_Hall>
   - Yang diambil: satu aksen utama berupa meja baca kayu ek gelap memanjang di tengah ruangan dengan deretan lampu baca berkap hijau zamrud (*banker lamps*) sebagai sumber cahaya hangat terarah.
   - Penyesuaian proyek: dipadatkan menjadi 1 meja baca utama `4.40 × 1.18 m` dengan 3 lampu hijau (tanpa 1 OmniLight per lampu; cahaya dibagi ke maks. 3 OmniLight ruang).

7. **NYPL — Rose Main Reading Room**
   - Tautan: <https://en.wikipedia.org/wiki/New_York_Public_Library_Main_Branch#Rose_Main_Reading_Room>
   - Yang diambil: sumbu simetri aksial antara pintu masuk, meja baca tengah, dan titik fokus belakang (podium buku besar/lectern) untuk memandu mata pemain masuk ke dalam ruangan.

### D. 2 Referensi Pixel Art HD-2D Bertema Perpustakaan / Arsip

8. **Octopath Traveler — Atlasdam Royal Academy & Octopath Traveler II — Montwise Library**
   - Tautan:
     - <https://octopathtraveler.fandom.com/wiki/Royal_Academy>
     - <https://octopathtraveler.fandom.com/wiki/Montwise>
   - Yang diambil: suasana perpustakaan malam hangat dengan berkas cahaya redup ke lantai gelap, debu halus melayang, serta rasio kecerahan rak ek gelap agar sprite karakter tetap terbaca jelas tanpa silau.

9. **Triangle Strategy — The Archives**
   - Tautan: <https://trianglestrategy.fandom.com/wiki/The_Archives>
   - Yang diambil: keterbacaan potongan sudut 3/4 (*cutaway*): tepi depan rendah/terbuka, meja ek berat di area tengah dengan jalur keliling lebar, dan tumpukan perkamen/buku sebagai aksen asimetri.

---

## 3. Spesifikasi Teknis Eksterior (`library`)

Diagram skematik: [`library_front_elevation_diagram.png`](diagrams/library_front_elevation_diagram.png)

### A. Amplop & Pengecekan Kavling
- **Batas kavling**: `5.80 m (L) × 4.40 m (D)`, tinggi maks **`6.50 m`**.
- **Ukuran bangunan**:
  - Plinth/podium dasar: `5.44 m (L) × 3.96 m (D) × 0.42 m (T)` (`z = -2.20..+1.76`), dengan bukaan depan bersih selebar `2.08 m` (`x = -1.04..+1.04`) agar **pintu tidak pernah tertimbun plinth**.
  - Tangga batu lebar: `2.16 m (L)`, 3 anak tangga (`0.10 m` naik × `0.30 m` tapak = total kedalaman `0.90 m`, `z = +1.30..+2.20`) dari trotoar `y = 0.12 m` ke ambang `y = 0.42 m`.
  - Total tapak X: **`5.56 m`** (di tepi cornice/pedimen) `<= 5.80 m` ✅
  - Total tapak Z: **`4.40 m`** (`z = -2.20..+2.20`, tangga masuk `0.46 m` ke ceruk plinth) `<= 4.40 m` ✅
  - Total tinggi Y: **`6.48 m`** (kupola + finial kuningan) `<= 6.50 m` ✅

### B. Rincian Komponen Fasad Depan (dari bawah ke atas)
| Komponen | Koordinat / Rentang Y | Ukuran (L × T × D) | Keterangan |
|---|---|---|---|
| Plinth / Podium batu gading | `y = 0.00..0.42 m` | `5.44 × 0.42 × 3.96 m` | Terpotong `2.08 m` di tengah depan untuk tangga |
| Tangga batu (3 tingkat) | `y = 0.12..0.42 m` | `2.16 × 0.30 × 0.90 m` | Tapak `0.30 m`, masuk `0.46 m` ke ceruk plinth |
| Badan utama batu gading | `y = 0.42..3.88 m` | `5.24 × 3.46 × 3.48 m` | Tanpa gerigi (*crenellation*), beda tegas dari Armory |
| **4 Pilar depan beralur (*fluted*)** | `y = 0.42..3.88 m` | `Ø 0.28 m`, tinggi `3.26 m` + alas/kapitel `0.20 m` | Posisi X: **`-2.14, -0.94, +0.94, +2.14 m`** |
| **Jarak antar pilar (center-to-center)** | — | Kiri **`1.20 m`** \| Tengah **`1.88 m`** \| Kanan **`1.20 m`** | Celah bersih: kiri/kanan `0.92 m`, tengah `1.60 m` |
| **2 Jendela lengkung tinggi** | `y = 1.08..3.23 m` | `0.64 × 2.15 m` (masing-masing) | Di `x = -1.54` dan `x = +1.54`, kaca timah, pendar amber hangat lembut |
| Entablature / Frieze | `y = 3.88..4.22 m` | `5.48 × 0.34 × 3.74 m` | Garis pemisah horizontal tegas di atas pilar |
| Pedimen segitiga | `y = 4.22..4.92 m` | Alas `5.56 m`, puncak `+0.70 m` | Memuat lambang unik **buku terbuka & gulungan** |
| Drum batu bundar | `y = 4.22..4.86 m` | `r = 1.38 m` (`Ø 2.76 m`) | Celah jendela atas sempit |
| Kubah perunggu patina | `y = 4.86..5.92 m` | `r = 1.42 m`, tinggi `1.06 m` | Rusuk kuningan tua `#7C6648`, warna kubah `#4A6468` |
| Kupola + Finial kuningan | `y = 5.92..6.48 m` | `r = 0.36 m` | Puncak total **`6.48 m <= 6.50 m`** |

### C. Pintu Masuk Standar (`BuildingStandards.build_standard_door_assembly`)
- Pemanggilan: `BuildingStandards.build_standard_door_assembly(parent, Vector3(0.0, 0.42, -0.36), Vector2(1.24, 1.82), mahogany_mat, ivory_frame_mat, step_mat, iron_mat, true)`
- Jenis daun pintu: **mahoni ganda (`double_leaf = true`)**, `1.24 m × 1.82 m` (`y = 0.42..2.24 m`) — warna `#5E3824` dengan selisih luminansi tinggi (`> 0.12`) terhadap dinding gading `#D4CBB8`.
- Kusen/bingkai gading: lebar `0.15 m` per sisi (`1.24 + 0.30 = 1.54 m <= 1.60 m` celah bersih pilar tengah), menjorok `>= 0.08 m`.
- Transom kaca lengkung di atas pintu: `1.24 m × 0.62 m` (`y = 2.24..2.86 m`), memancarkan cahaya hangat lembut ke tangga.
- **Anchor & Label**:
  - `DoorAnchor = Vector3(0.0, 0.42, 0.34)`
  - `ReturnAnchor = Vector3(0.0, 0.0, 2.05)`
  - Label pintu: `door_label_y = 3.55`, `door_label_z = -0.10` (di atas transom, di bawah entablature — **tidak menutupi daun pintu maupun lambang pedimen**).
- **Anggaran cahaya eksterior**: maks. **2 `OmniLight3D`** tanpa bayangan (`shadow_enabled = false`) mengapit tangga + 2 lentera `LayeredOrganicFlame`.

---

## 4. Spesifikasi Teknis Interior (`library`)

Diagram skematik: [`library_floorplan_diagram.png`](diagrams/library_floorplan_diagram.png)

### A. Ukuran Ruangan & Potongan Dinding Depan
- **Ukuran bersih aula**: **`11.20 m (X) × 8.40 m (Z) × 3.45 m (Y)`** (`x = -5.60..+5.60`, `z = -4.20..+4.20`).
  *(Menggantikan tata ruang placeholder lama `18 × 12` ubin di `building_interior.gd` agar seluruh aula, rak tinggi, meja baca, balkon belakang, Aurelia, dan pintu keluar muat utuh dalam kamera game tanpa tertabrak HUD.)*
- **Dinding selatan (depan kamera)**: dipotong rendah **`0.44 m`** di seluruh sisi selatan.
- **Pintu keluar**: bukaan lebar **`2.00 m`** di `(0.0, 0.0, +4.20)`, `ExitAnchor = Vector3(0.0, 0.0, 3.92)`.
- **Aturan garis pandang**: **tidak ada rak tinggi** di selatan `z = +1.05`.

### B. Lantai Atas Dekoratif (Hanya Sisi Belakang — Tidak Bisa Dinaiki)
- **Posisi mezzanine**: `x = -5.40..+5.40`, **`z = -4.20..-2.85`** (kedalaman `1.35 m`), elevasi dek `y = 2.18 m`, pagar langkan kayu `0.62 m` (`y = 2.18..2.80 m`).
- **Tangga dekoratif**: di sudut timur laut (`x = +3.80..+4.92`, `z = -2.85..-1.95`, bersih di sebelah kiri rak samping timur), diblokir di `y = 0.0` memakai `BuildingStandards.add_nonwalkable_stair_blocker(parent, pos, size)`.
- Karena mezzanine berakhir di `z = -2.85`, balkon atas **tidak pernah menjorok ke atas area jalan pemain** maupun menutupi karakter dari kamera depan.

### C. Tata Letak & Jumlah Rak Buku (12 Rak Simetris Menjulang)
| Kelompok | Jumlah | Posisi | Ukuran (L × T × D) | Keterangan |
|---|---|---|---|---|
| Rak belakang bawah | 4 | `z = -3.95`, `x = -4.05, -1.65, +1.65, +4.05` | `1.85 × 2.10 × 0.45 m` | Celah tengah disisakan untuk podium buku & lambang dinding |
| Rak belakang atas (mezzanine) | 4 | `z = -3.95`, `y = 2.18..3.43 m`, `x` sejajar rak bawah | `1.85 × 1.25 × 0.45 m` | Menjulang menyentuh plafon `3.45 m` |
| Rak samping barat | 2 | `x = -5.25`, `z = -1.85` dan `z = +0.15` | `1.80 (Z) × 2.95 (T) × 0.48 (X)` | Ujung depan di **`z = +1.05 <= +1.20`** (depan tetap terbuka) |
| Rak samping timur | 2 | `x = +5.25`, `z = -1.85` dan `z = +0.15` | `1.80 (Z) × 2.95 (T) × 0.48 (X)` | Simetris dengan dinding barat, ujung depan di **`z = +1.05`** |
| **Total** | **12 rak** | — | — | Semua memakai collision solid |

### D. Meja Baca Tengah & Jalur Jalan (`>= MIN_WALKWAY_WIDTH = 1.50 m`)
- **Meja baca panjang**: **`4.40 m (X) × 0.80 m (Y) × 1.18 m (Z)`**, pusat di `(0.0, 0.0, +0.25)` (`x = -2.20..+2.20`, `z = -0.34..+0.84`).
- **3 Lampu baca kap hijau**: di `x = -1.45, 0.0, +1.45` di atas meja.
- **4 Kursi baca**: 2 di sisi utara (`z = -0.82`) dan 2 di sisi selatan (`z = +1.32`), dimiringkan sedikit `-4°..+7°` agar alami.
- **Lebar jalur keliling (loop)**:
  - Lorong barat (muka rak barat `-5.01` ke ujung meja `-2.20`): `2.81 m` (tetap **`>= 1.95 m`** bersih setelah bola dunia & tangga geser).
  - Lorong timur (ujung meja `+2.20` ke muka rak timur `+5.01`): `2.81 m` (tetap **`>= 1.95 m`** bersih setelah lemari katalog & rak gulungan).
  - Lorong belakang (muka mezzanine `-2.85` ke kursi utara `-0.85`): **`2.00 m`** bersih.
  - Lorong depan (sisi selatan kursi baca `+1.54` ke dinding dalam selatan `+4.06`): **`2.52 m`** bersih (lega bahkan dengan posisi Aurelia & tumpukan buku).
- **NPC Aurelia**: `NPCAnchor = Vector3(-1.85, 0.0, 2.05)` (di sisi kiri-depan meja baca, bersih dari kursi baca dan pintu keluar).
- **Anggaran cahaya interior**: maks. **3 `OmniLight3D`** tanpa bayangan (`shadow_enabled = false`), `metallic_specular = 0.0`, `emission_enabled = false` pada dinding/lantai.

---

## 5. Daftar Prop & Karakter (`10 prop + 1 NPC + lambang`)

| No | ID Aset yang Direncanakan | Jenis / Fungsi | Penempatan |
|---|---|---|---|
| 1 | `sign_library_open_book` | Lambang buku terbuka & gulungan | Pedimen eksterior & dinding tengah belakang interior |
| 2 | `prop_library_bookshelf_tall` | Rak buku ek gelap tinggi (variasi isi) | 12 unit (dinding utara bawah/atas + barat + timur) |
| 3 | `prop_library_rolling_ladder` | Tangga kayu geser pada rel | Menyandar di rak barat & rak utara kiri (miring ringan) |
| 4 | `prop_library_green_lamp` | Lampu baca kuningan berkap hijau zamrud | 3 unit di atas meja baca panjang |
| 5 | `prop_library_globe` | Bola dunia kuno rangka kuningan | Sisi barat-belakang (`-3.35, 0, -1.80`) |
| 6 | `prop_library_catalog_cabinet` | Lemari laci katalog indeks | Sisi timur-tengah (`+4.25, 0, -1.10`) |
| 7 | `prop_library_scroll_rack` | Rak gulungan perkamen | Sisi timur-depan (`+4.35, 0, +0.95`) |
| 8 | `prop_library_lectern` | Podium buku besar terbuka | Titik fokus tengah belakang (`0.0, 0.0, -2.15`) |
| 9 | `prop_library_book_stacks` | Tumpukan buku berserakan & peti arsip | Asimetris di sudut meja, lantai barat-depan, timur-depan |
| 10 | `prop_library_chair` | Kursi kayu baca bersandaran | 4 unit di utara/selatan meja baca |
| 11 | `librarian_aurelia` | Sprite khusus Aurelia (pustakawan berjubah biru malam & kacamata tipis) | `NPCAnchor (-1.85, 0.0, 2.05)` |

---

## 6. Palet Warna Gading (Berbeda Tegas dari Armory & Rumah Ksatria)

Nilai malam hari diredupkan (~`0.76`) agar batu gading tetap terbaca jelas sebagai **bangunan terang-hangat**, namun **tanpa silau putih** seperti kasus dinding `cottage_se` sebelum revisi.

| Elemen | Nama Warna | Hex | Perbedaan vs Armory / Rumah Ksatria |
|---|---|---|---|
| Dinding batu utama | Gading hangat (*Ivory Stone*) | `#D4CBB8` | Jauh lebih terang & krem dibanding abu gelap Armory/house_se |
| Bayangan / relung batu | Batu gading teduh | `#A69D8B` | Kontras lembut, tidak kebiruan |
| Nat mortar | Kelabu tanah hangat | `#6E675C` | Tidak memakai garis hitam pekat |
| Pilar, lis, pedimen | Gading pucat | `#DFD7C4` | Diberi tint malam `~0.76` agar zero white blowout |
| Kubah utama | Perunggu patina (*Patina Bronze*) | `#4A6468` | Unik di seluruh kota (bukan merah/slate/plum) |
| Rusuk kubah | Kuningan tua | `#7C6648` | Aksen klasik non-emisif |
| Daun pintu ganda | Mahoni gelap | `#5E3824` | Kontras luminansi kuat terhadap dinding gading |
| Rak & meja baca | Kayu ek gelap (*Dark Oak*) | `#4A3324` | Menjaga kontras karakter & buku |
| Kap lampu baca | Hijau zamrud (*Emerald Glass*) | `#2F7D57` | Aksen interior ikonik ruang baca |
| Aksen logam/finial | Kuningan (*Brass*) | `#C8A24A` | Diredam agar tidak silau |
| Karpet & jubah Aurelia | Biru malam (*Midnight Blue*) | `#364266` | Selaras tema malam kerajaan tanpa neon |

---

## 7. Tanda Pemakaian & Asimetri Terencana (Anti-Slop)
- Debu tipis dan bekas aus pada 3 anak tangga masuk serta bagian tengah lorong meja baca.
- Tangga kayu geser diletakkan tidak simetris (1 di rak utara-kiri, 1 sedikit miring di rak barat).
- 4 kursi baca sedikit berputar tidak seragam (`-4°` hingga `+7°`) dengan 1 kursi agak ditarik keluar.
- Tumpukan buku berserakan dan beberapa buku miring di rak bawah; tidak semua rak terisi penuh 100%.
- Variasi noda kelembapan halus di pangkal plinth gading dan lumut tipis di sisi luar kubah patina.

---

## 8. Diagram Skematik Spesifikasi

- **Tampak Depan (Front Elevation)**: [`docs/diagrams/library_front_elevation_diagram.png`](diagrams/library_front_elevation_diagram.png)
- **Denah Interior (Floorplan)**: [`docs/diagrams/library_floorplan_diagram.png`](diagrams/library_floorplan_diagram.png)

> Keduanya adalah diagram garis-dan-kotak berlabel yang dibuat dari skrip [`tools/generate_library_spec_diagrams.py`](../tools/generate_library_spec_diagrams.py) sebagai bagian dari spesifikasi teknis (bukan ilustrasi konsep).
