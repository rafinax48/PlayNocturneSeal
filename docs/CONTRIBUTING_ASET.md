# Panduan Kontribusi Aset — Nocturne Seal

> **Status Terkini (`feat/rombak-12-bangunan`):**
> - **Aset Bangunan Non-Karakter:** **130/130 SELESAI** & terintegrasi (0 konflik) dari 4 cabang aset (`aset/blacksmith`, `aset/tavern`, `aset/market-bakery`, `aset/library-manor`).
> - **Objek Jalanan 3D (Tahap 16A–16C-2):** **SELESAI** & ter-merge (`--no-ff`) memakai **Super-Atlas `256×256`** (`assets/textures/hd2d/street_3d/street_props_atlas_256.png`) dan Air Mancur Bulan mengalir (`r = 0.78 m`).
> - **KARAKTER TERKUNCI:** Seluruh `assets/sprites/characters/` dan `assets/sprites/npcs/` dikunci total berdasarkan folder.

Dokumen ini menjadi panduan standar bagi seluruh anggota tim yang memelihara atau menambah aset bangunan dan objek jalanan 3D (terdaftar di [`docs/asset_manifest.md`](asset_manifest.md)), agar pengerjaan paralel berjalan **tanpa konflik merge**, tanpa merusak kode game, dan lolos verifikasi otomatis.

---

## KARAKTER TERKUNCI

> **ATURAN KERAS (DIKUNCI BERDASARKAN FOLDER):**
> Seluruh isi folder karakter berikut berstatus **KARAKTER TERKUNCI** dan **bukan** bagian dari pekerjaan penggantian aset bangunan:
> - `assets/sprites/characters/` (sprite MC lama overworld & combat: `mc_cewe_*`, `mc_cowo_*`)
> - `assets/sprites/npcs/` (seluruh NPC bangunan, `royal_guard.png`, dan warga kota)
>
> **Pengecualian Terkontrol (`battle_v2/` — Tahap 18B–18C):**
> - **HANYA FILE BARU** di subfolder `assets/sprites/characters/battle_v2/` yang diizinkan untuk pose battle & overlay senjata MC (`mc_cowo_pose_*`, `mc_cewe_pose_*`, `mc_cowo_weapon_*`, `mc_cewe_weapon_*`). Dilarang menimpa atau menghapus berkas MC lama di root `assets/sprites/characters/`.
> - Pemasangan pose battle wajib lewat `tools/install_battle_pose.py --weapon <id> --mc <male|female> --input-r <raw_r> --input-l <raw_l>` (`--scale-ref upright`, target `57 px`, `foot_y=61`, sel `64×64`, sheet R & L digenerasi terpisah bukan flip) dan lolos `tools/validate_asset_pr.py --mode battle_pose` (palet `>= 88%`, tinggi `54–57 px`, edge luma `45–100`, `0 px` magenta).
> - Untuk prompt Nano Banana **Grace (`mc_cewe`)**, wajib memakai referensi `mc_cewe_combat_sheet.png` (bukan Gavin), menyertakan `"Grace's bracers are leather-silver"`, serta menjaga rambut, kostum, dan palet persis sama dengan referensi.
> - **Setiap PR yang mengubah atau menghapus berkas lama di `assets/sprites/characters/` atau menyentuh `assets/sprites/npcs/` otomatis DITOLAK oleh `tools/validate_asset_pr.py`.**

---

## 1. Aturan Nama Berkas, Ukuran, & Gaya Visual

1. **Nama berkas dan path wajib 100% identik** dengan berkas lama yang tercantum pada [`docs/asset_manifest.md`](asset_manifest.md) (130 aset bangunan non-karakter). Jangan mengganti nama, memindahkan folder, atau menambahkan akhiran seperti `_v2` atau `_final`.
2. **Dimensi piksel (`Lebar × Tinggi`) wajib sama persis** dengan kolom `Ukuran` di `docs/asset_manifest.md`. Skala UV bangunan (`32 px/m`) dan `pixel_size` prop di skrip Godot bergantung langsung pada dimensi tersebut.
3. **Format berkas:** PNG 8-bit RGBA (untuk prop, tanda, dan decal berlatar transparan) atau PNG RGB/RGBA (untuk tekstur ubin dinding/lantai/atap). Dilarang menyimpan JPEG/WebP yang diganti ekstensi menjadi `.png`.
4. **Standar Gaya Piksel & Lembar Gaya (WAJIB BLOK GAYA BAKU):**
   - **WAJIB:** Setiap kontributor **harus menggunakan BLOK GAYA BAKU** dan templat prompt di **[`docs/nano_banana_batch_plan.md`](nano_banana_batch_plan.md)** serta memproses hasil mentah lewat `tools/process_nano_banana_sheet.py`.
   - Resolusi permukaan `32 px/m`, filter `Nearest` (tepi piksel tajam, **tanpa blur / anti-aliasing lembut**).
   - **Luma tepi prop/tanda/decal transparan (*outline/edge luminance*):** rata-rata luma piksel tepi non-transparan wajib berada di rentang **`45 – 100`** (**GAGAL KERAS jika `< 35`** karena garis luar hitam pekat `#000000` merusak integrasi HD-2D malam; khusus lapisan api emisif `flame_*.png`, batas atas 100 dikecualikan agar inti api kuning-oranye tetap berpendar alami sambil tetap mewajibkan `>= 45`). *Catatan teknis:* ambang lama `60–100` hanya relevan untuk sprite karakter (yang kini berstatus **KARAKTER TERKUNCI**); untuk prop logam, besi tempa, kayu hangus, dan batu gelap, memaksa luma tepi `>= 60` atau menaikkan batas bawah *despill* (`48 -> 64`) justru memucatkan tepi dan menciptakan *halo* semu.
   - **Bebas sisa magenta (*chroma-key residue*):** wajib **`0 piksel`** dengan `alpha > 0` yang warnanya mendekati `#FF00FF` (`R > 180`, `B > 180`, `G < 110`). Terdeteksi 1 piksel saja langsung **GAGAL** di validator.
   - **Tekstur berulang (*seamless tiling* — dinding, lantai, atap, batu, kayu, besi tempa `64×64` / `128×128` px):** **WAJIB dibuat secara prosedural seamless dan lulus uji tegel 3×3** tanpa bingkai tepi atau jahitan terlihat (`32 px/m`, filter `Nearest`). **Dilarang** memakai Nano Banana untuk menghasilkan ubin berulang (*seamless tile*).
   - **Nano Banana HANYA untuk elemen non-berulang:** prop transparan, papan nama (`sign_*`), daun pintu panel utuh, rumpun daun pohon malam (`street_foliage_*.png`), dan panel aksen non-berulang pada Super-Atlas jalanan (`relief air mancur`, `kanopi lapak`, `stensil peti Guild`, `taplak meja`).
   - **Prop & decal:** jaga orientasi dan jangkar bawah (*bottom-aligned*) agar prop tidak melayang dari meja atau lantai.

### 1.5 Standar Super-Atlas Jalanan 3D (`256×256`) & Per-Lot Cell Merge
- Seluruh objek jalanan 3D di kota (`stages/kingdom_street_3d_meshes.gd`) memakai satu **Super-Atlas `256×256`** (`assets/textures/hd2d/street_3d/street_props_atlas_256.png`, grid `4×4` slot `64×64 px`, `Nearest`, `32 px/m`):
  - **Slot 0–5, 10–11:** ubin material berulang prosedural seamless (lulus uji tegel 3×3: besi tempa, kuningan tua, papan ek, batu plinth, kulit kayu, batu basah, ek gelap, besi gelap).
  - **Slot 6–9:** 4 panel aksen non-berulang Nano Banana (relief bulan air mancur, kanopi lapak bergaris, stensil peti Guild, taplak kain malam).
- Geometri digabung per sel kavling (`StreetPropLotCells`, AABB kompak `<= 12 m`) agar batas `gl_compatibility` tetap terjaga (**24 OmniLight3D total, `<= 6` statis, `<= 7` berjalan, 0 mesh > 8**). Detail tipis (jeruji pagar, jari-jari roda gerobak, simpai tong, rangka kawat lentera, barang dagangan kecil) wajib masuk lapisan **`micro` (`cast_shadow = OFF`)**, dan bayangan kontak jalanan digabung pada lapisan `contact_shadow` per sel.

---

## 2. Acuan Skala Prop terhadap Karakter Aktif

Skala seluruh prop dan furnitur mengacu pada pengukuran langsung sprite karakter terkunci yang aktif saat ini di `assets/sprites/characters/` dan `assets/sprites/npcs/`:

| Kelompok Karakter Aktif | Ukuran Sel Frame | Tinggi Sel Dunia (`sprite_height_m`) | Kepadatan Piksel | Tinggi Figur Terlihat | Lebar Figur Terlihat |
| :--- | :---: | :---: | :---: | :---: | :---: |
| Player MC (`mc_cewe_sheet.png`, `mc_cowo_sheet.png`) | `64×64 px` | `1.68 m` | `38.1 px/m` | **`56 px` (`1.47 m`)** | `35–42 px` (`0.92–1.10 m`) |
| NPC Dewasa (20 sprite aktif di `assets/sprites/npcs/`) | `64×64 px` | `1.68 m` | `38.1 px/m` | **`56–57 px` (`1.47–1.50 m`)** | `21–32 px` (`0.55–0.84 m`) |
| NPC Anak (`child_play_1/2.png`, `child_walk.png`) | `64×64 px` | `1.18 m` | `54.2 px/m` | **`50 px` (`0.92 m`)** | `24–38 px` (`0.44–0.70 m`) |

### Pedoman Proporsi Prop terhadap Karakter Dewasa (`1.47–1.50 m`)
- **Tekstur permukaan bangunan (dinding, lantai, atap):** tetap `32 px/m` (`64×64 px = 2.0×2.0 m`, balok batu/papan ~`0.5 m`).
- **Kursi, bangku, peti kecil, keranjang, pot:** tinggi dunia `0.55 – 0.85 m` (~`37% – 58%` tinggi figur MC).
- **Meja makan, konter toko, meja kerja, landasan tempa:** tinggi dunia `0.85 – 1.18 m` (~`58% – 80%` tinggi figur MC; pastikan kepala & bahu NPC tetap terbaca jelas di belakang konter).
- **Rak pendek, lemari katalog, tumpukan tong/peti:** tinggi dunia `1.10 – 1.45 m` (~`75% – 98%` tinggi figur MC).
- **Rak tinggi, lemari pajang belakang, panji dinding:** tinggi dunia `1.60 – 2.40 m` (~`1.1× – 1.6×` tinggi figur MC; hanya ditempatkan di dinding utara/samping, tidak di depan kamera).

---

## 3. Folder yang Boleh Disentuh & Larangan Keras

### Diizinkan
- **`assets/buildings/`** — **HANYA** berkas PNG prop, tanda, decal, dan tekstur bangunan yang terdaftar pada cabang kerja Anda di [`docs/asset_manifest.md`](asset_manifest.md) (beserta pembaruan `*.png.import` yang otomatis dihasilkan Godot jika diperlukan).
- **`docs/`** — pembaruan status centang atau catatan aset pada dokumentasi terkait (lampiran screenshot perbandingan ditaruh di deskripsi PR, bukan di folder `assets/`).

### Dilarang Keras
- **DILARANG menyentuh folder `assets/sprites/characters/` dan `assets/sprites/npcs/`** (**KARAKTER TERKUNCI** — otomatis ditolak validator).
- **DILARANG mengubah, menambah, atau menghapus berkas `.gd` atau `.tscn`** (termasuk skrip bangunan di `scenes/buildings/`, `stages/`, `autoload/`, `entities/`, `ui/`, `systems/`).
- **DILARANG mengubah `project.godot`, `*.tres`, `data/*.json`, atau berkas `nocturne_save.json`**.
- **DILARANG menyimpan kunci API, `.env`, gambar mentah resolusi tinggi, atau berkas cache `.godot/`** ke dalam commit.
- **DILARANG menyentuh aset di luar cabang kerja Anda.** Pembagian **4 cabang seimbang** di `docs/asset_manifest.md` memiliki **0 berkas tumpang-tindih** untuk 4 kontributor (`27–40` berkas/orang, total **130 aset**):
  - `aset/blacksmith` (27 aset: `blacksmith` 23 + `shared (api)` 4)
  - `aset/tavern` (31 aset: `tavern`)
  - `aset/market-bakery` (32 aset: `cottage_se` 16, `market_hall` 14, `apothecary` 1, `house_se` 1)
  - `aset/library-manor` (40 aset: `library` 20, `noble_manor` 20)

Jika penggantian aset benar-benar membutuhkan penyesuaian posisi/skala di skrip `.gd`, **jangan ubah `.gd` di PR aset**—catat permintaan koordinatnya di deskripsi PR agar ditangani terpisah oleh maintainer kode.

---

## 4. Alur Kerja Cabang & Menjalankan Skrip Pemroses di `tools/`

### Langkah Git (Dari `feat/rombak-12-bangunan`)
```bash
git checkout feat/rombak-12-bangunan
git pull origin feat/rombak-12-bangunan
git checkout -b aset/market-bakery   # sesuaikan dengan cabang tugas Anda
```

### Skrip Pemroses Lembar (*Prop/Texture Sheet Processors*) di `tools/`
Gunakan **jalur pemroses baku `tools/process_nano_banana_sheet.py`** untuk memotong lembar grid, menghapus latar magenta `#FF00FF`, menurunkan resolusi dengan `Nearest`, mengkuantisasi palet, dan langsung menjalankan validasi `tools/validate_asset_pr.py`:

```powershell
# Contoh 1: Memproses lembar grid 2x1 ke folder staging (aman, tidak menimpa assets/)
python tools/process_nano_banana_sheet.py --input scratch/raw_sheet.png --cols 2 --rows 1 --targets assets/buildings/props/prop_market_spice_baskets.png assets/buildings/props/sign_market_scale_lantern.png --out-dir scratch/staged

# Contoh 2: Menulis langsung ke assets/ saat siap commit di cabang aset Anda
python tools/process_nano_banana_sheet.py --input scratch/raw_sheet.png --cols 2 --rows 1 --targets assets/buildings/props/prop_market_spice_baskets.png assets/buildings/props/sign_market_scale_lantern.png --write-to-assets
```

Skrip pemroses bangunan lama di `tools/` tetap tersedia sebagai referensi teknis ukuran/koordinat prop:

| Cakupan Bangunan | Skrip Referensi Prop | Skrip Referensi Tekstur |
| :--- | :--- | :--- |
| Umum / Lembar Nano Banana | `tools/process_nano_banana_sheet.py` | `tools/unify_hd2d_texel_density.py` |
| `cottage_se` (Toko Roti) | `tools/process_otto_and_bakery_props.py` | `tools/generate_bakery_textures.py` |
| `market_hall` (Pasar Malam) | `tools/process_pip_and_market_props.py` | `tools/generate_market_textures.py` |
| `library` (Arsip Kerajaan) | `tools/process_aurelia_and_library_props.py` | `tools/generate_library_textures.py` |
| `noble_manor` (Rumah Bangsawan) | `tools/process_valerian_and_manor_props.py` | `tools/generate_manor_textures.py` |
| `blacksmith` (Pandai Besi) | `tools/process_borin_and_blacksmith_props.py` | `tools/generate_blacksmith_textures.py` |
| `tavern` (Moonlit Tankard) | `tools/process_bram_and_tavern_props.py` | `tools/generate_tavern_textures.py` |

> **Catatan:** Jangan menyimpan lembar mentah Nano Banana beresolusi besar (1024×1024) di dalam folder `assets/`. Taruh bahan mentah di luar repo atau di dalam folder `scratch/` (sudah dikecualikan `.gitignore`).

---

## 5. Verifikasi Wajib Sebelum Membuat Pull Request

Jalankan **ketiga perintah berikut** dari root proyek sebelum membuka PR. Seluruh pengujian wajib memakai `NOCTURNE_NO_SAVE=1` agar save game lokal tidak berubah.

### (1) Validator PR Aset Otomatis
Memeriksa kecocokan nama & ukuran terhadap `docs/asset_manifest.md`, memastikan folder **KARAKTER TERKUNCI** (`assets/sprites/characters/`, `assets/sprites/npcs/`) serta `.gd`/`.tscn` tidak tersentuh, mengecek luma tepi prop transparan `45–100` (GAGAL KERAS `< 35`), serta memastikan **0 piksel sisa magenta**:
```powershell
python tools/validate_asset_pr.py --base feat/rombak-12-bangunan
```
Untuk menguji berkas tertentu secara langsung (misalnya sebelum commit):
```powershell
python tools/validate_asset_pr.py --files assets/buildings/props/prop_market_spice_baskets.png assets/buildings/textures/roof_tavern_cedar_shingle.png
```

### (2) Cek Integritas Proyek Godot (Wajib 0 Error, 0 Warning)
```powershell
python .agent/skills/godot-nodes-scenes/scripts/check_godot_project.py .
```

### (3) Audit Visual & QA Master di Godot (Dengan `NOCTURNE_NO_SAVE=1`)
Jalankan skrip audit seragam untuk mengambil screenshot eksterior & interior (kamera, jarak, dan pencahayaan malam yang identik) sekaligus memastikan 0 error Godot, FPS ≥ 58 kota / ≥ 59 interior, dan ReturnAnchor/NPC tetap berfungsi:
```powershell
$env:NOCTURNE_NO_SAVE='1'
$env:PASS_TAG='pr_check'
$env:OUT_SUBDIR='shots_pr_check'
$env:MEASURE_PERF='1'
$env:FULL_CHECK='1'
godot --path . res://tools/audit_master_qa.tscn --resolution 1280x720
```
*(Untuk uji cepat screenshot tanpa 100 siklus, biarkan `STRESS_100` tidak diset; untuk QA final, tambahkan `$env:STRESS_100='1'`.)*

---

## 6. Format Wajib Pull Request

Setiap PR aset **wajib** memuat:
1. **Judul PR:** `[Aset/<cabang>] Ganti <jumlah> aset PIL ke Nano Banana (<nama bangunan>)`
2. **Target base branch:** `feat/rombak-12-bangunan`
3. **Daftar berkas yang diganti** (cocok dengan `docs/asset_manifest.md` + ukuran `WxH`).
4. **Screenshot Sebelum vs Sesudah** dari dalam game (hasil `tools/audit_master_qa.tscn` pada posisi kamera yang sama, malam hari, dengan karakter pemain aktif berdiri di dekat bangunan/prop).
5. **Hasil tempelan output CLI** dari `tools/validate_asset_pr.py` dan `check_godot_project.py` (0 error, 0 warning).
6. **Konfirmasi checklist:** tidak ada perubahan di folder **KARAKTER TERKUNCI**, tidak ada `.gd`/`.tscn` berubah, tidak ada perubahan `nocturne_save.json`.

---

## 7. Contoh PR Dummy (Template Siap Pakai)

Berikut contoh teks Pull Request yang benar untuk mengganti 2 aset di cabang `aset/market-bakery`:

```markdown
### Judul PR
[Aset/market-bakery] Ganti 2 prop PIL Night Market Hall ke Nano Banana

### Ringkasan
Mengganti 2 prop placeholder buatan skrip PIL dengan aset piksel-art Nano Banana yang mengikuti lembar gaya HD-2D Nocturne Seal (garis luar lembut luma 45–100 tanpa hitam pekat < 35, 0 piksel sisa magenta, skala proporsional terhadap karakter aktif 1.47–1.50 m, filter Nearest).

### Cabang & Cakupan
- **Source branch:** `aset/market-bakery`
- **Target branch:** `feat/rombak-12-bangunan`
- **Folder tersentuh:** HANYA `assets/buildings/props/` (0 berkas karakter, 0 berkas `.gd`/`.tscn` berubah)

### Daftar Berkas yang Diganti
| Berkas | Ukuran | Bangunan | Luma Tepi | Status Manifest |
| :--- | :---: | :--- | :---: | :---: |
| `assets/buildings/props/prop_market_spice_baskets.png` | `80x56` | `market_hall` | `76.8` (PASS) | Cocok (`80x56`) |
| `assets/buildings/props/sign_market_scale_lantern.png` | `64x48` | `market_hall` | `81.2` (PASS) | Cocok (`64x48`) |

### Screenshot Sebelum vs Sesudah (Kamera Seragam `audit_master_qa.tscn`)
| Sebelum (PIL) | Sesudah (Nano Banana) |
| :---: | :---: |
| ![Market Sebelum](link_screenshot_before_market_hall.png) | ![Market Sesudah](link_screenshot_after_market_hall.png) |

### Bukti Validasi Otomatis
- `python tools/validate_asset_pr.py --base feat/rombak-12-bangunan` -> **PASS (2/2 berkas lolos manifest, dimensi, scope folder, kunci karakter, luma tepi 45–100, 0 sisa magenta)**
- `python .agent/skills/godot-nodes-scenes/scripts/check_godot_project.py .` -> **Summary: 0 errors, 0 warnings**
- `NOCTURNE_NO_SAVE=1 godot --path . res://tools/audit_master_qa.tscn --resolution 1280x720` -> **0 Godot errors, interior 60.0 FPS, dialog Pip OK**

### Checklist Wajib
- [x] Nama berkas & ukuran piksel 100% cocok dengan `docs/asset_manifest.md`
- [x] Tidak menyentuh folder KARAKTER TERKUNCI (`assets/sprites/characters/`, `assets/sprites/npcs/`)
- [x] Tidak ada berkas `.gd`, `.tscn`, `.tres`, atau `project.godot` yang diubah
- [x] Tidak ada kunci API, `.env`, atau `nocturne_save.json` yang ikut ter-commit
- [x] Screenshot sebelum & sesudah diambil dari dalam game (`NOCTURNE_NO_SAVE=1`)
```
