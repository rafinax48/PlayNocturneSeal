# Panduan Kontribusi Penggantian Aset Nano Banana — Nocturne Seal

Dokumen ini menjadi panduan standar bagi seluruh anggota tim yang mengganti aset sementara buatan skrip PIL (terdaftar di [`docs/asset_manifest.md`](asset_manifest.md)) dengan aset piksel-art Nano Banana, agar pengerjaan paralel oleh beberapa orang berjalan **tanpa konflik merge**, tanpa merusak kode game, dan lolos verifikasi otomatis.

---

## 1. Aturan Nama Berkas, Ukuran, & Gaya Visual

1. **Nama berkas dan path wajib 100% identik** dengan berkas lama yang tercantum pada [`docs/asset_manifest.md`](asset_manifest.md). Jangan mengganti nama, memindahkan folder, atau menambahkan akhiran seperti `_v2` atau `_final`.
2. **Dimensi piksel (`Lebar × Tinggi`) wajib sama persis** dengan kolom `Ukuran` di `docs/asset_manifest.md`. Skala UV bangunan (`32 px/m`) dan `pixel_size` sprite di skrip Godot bergantung langsung pada dimensi tersebut.
3. **Format berkas:** PNG 8-bit RGBA (untuk sprite NPC, prop, dan decal berlatar transparan) atau PNG RGB/RGBA (untuk tekstur ubin dinding/lantai/atap). Dilarang menyimpan JPEG/WebP yang diganti ekstensi menjadi `.png`.
4. **Standar Gaya Piksel & Lembar Gaya (WAJIB BLOK GAYA BAKU):**
   - **WAJIB:** Setiap kontributor **harus menggunakan BLOK GAYA BAKU** dan templat prompt di **[`docs/nano_banana_batch_plan.md`](nano_banana_batch_plan.md)** serta memproses hasil mentah lewat `tools/process_nano_banana_sheet.py`.
   - **Aturan seragam NPC:** Seluruh 5 sprite NPC (`aset/npc-sprites`) **wajib dikerjakan oleh satu orang saja** agar gaya, tinggi, dan garis luar seragam dengan Kuroha (`57 px = 1.50 m`).
   - Resolusi permukaan `32 px/m`, filter `Nearest` (tepi piksel tajam, **tanpa blur / anti-aliasing lembut**).
   - **Sprite NPC (`128×64` px = 2 frame idle horizontal `64×64` px):**
     - **Proporsi tinggi terhadap Kuroha:** tinggi figur terlihat (*visible bounding box* pada frame 0 `64×64`) wajib berada dalam rentang **`0.90× – 1.08×` Kuroha** (`51–61 px`, referensi Kuroha `57 px`).
     - **Luma tepi sprite (*outline/edge luminance*):** rata-rata luma piksel tepi non-transparan wajib berada di rentang **`60 – 100`** (garis luar gelap berwarna lembut sesuai gaya HD-2D Nano Banana, **bukan** hitam pekat `#000000` dengan luma 15–38).
   - **Tekstur dinding, lantai, dan atap (`64×64` / `128×128` px):** wajib *seamless* tanpa bingkai tepi (uji susunan 3×3).
   - **Prop & decal:** jaga orientasi dan jangkar bawah (*bottom-aligned*) agar prop tidak melayang dari meja atau lantai.

---

## 2. Folder yang Boleh Disentuh & Larangan Keras

### Diizinkan
- **`assets/`** — **HANYA** berkas PNG yang terdaftar pada cabang kerja Anda di [`docs/asset_manifest.md`](asset_manifest.md) (beserta pembaruan `*.png.import` yang otomatis dihasilkan Godot jika diperlukan).
- **`docs/`** — pembaruan status centang atau catatan aset pada dokumentasi terkait (dan lampiran screenshot perbandingan di deskripsi PR, bukan ditaruh di folder `assets/`).

### Dilarang Keras
- **DILARANG mengubah, menambah, atau menghapus berkas `.gd` atau `.tscn`** (termasuk skrip bangunan di `scenes/buildings/`, `stages/`, `autoload/`, `entities/`, `ui/`, `systems/`).
- **DILARANG mengubah `project.godot`, `*.tres`, `data/*.json`, atau berkas `nocturne_save.json`**.
- **DILARANG menyimpan kunci API, `.env`, gambar mentah resolusi tinggi, atau berkas cache `.godot/`** ke dalam commit.
- **DILARANG menyentuh aset di luar cabang kerja Anda.** Pembagian 5 cabang seimbang di `docs/asset_manifest.md` dirancang memiliki **0 berkas tumpang-tindih** untuk 4 kontributor (`31–40` berkas/orang):
  - `aset/npc-sprites` (5 sprite NPC — **wajib 1 orang khusus**, dapat digabung oleh pemilik `aset/blacksmith`)
  - `aset/blacksmith` (27 aset: `blacksmith` 23 + `shared (api)` 4)
  - `aset/tavern` (31 aset: `tavern`)
  - `aset/market-bakery` (32 aset: `cottage_se` 16, `market_hall` 14, 2 tekstur legacy)
  - `aset/library-manor` (40 aset: `library` 20, `noble_manor` 20)

Jika penggantian aset benar-benar membutuhkan penyesuaian posisi/skala di skrip `.gd`, **jangan ubah `.gd` di PR aset**—catat permintaan koordinatnya di deskripsi PR agar ditangani terpisah oleh maintainer kode.

---

## 3. Alur Kerja Cabang & Menjalankan Skrip Pemroses di `tools/`

### Langkah Git (Dari `feat/rombak-12-bangunan`)
```bash
git checkout feat/rombak-12-bangunan
git pull origin feat/rombak-12-bangunan
git checkout -b aset/npc-sprites   # sesuaikan dengan cabang tugas Anda
```

### Skrip Pemroses Lembar (*Sprite/Prop Sheet Processors*) di `tools/`
Gunakan **jalur pemroses baku `tools/process_nano_banana_sheet.py`** untuk memotong lembar grid, menghapus latar magenta `#FF00FF`, menurunkan resolusi dengan `Nearest`, mengkuantisasi palet, dan langsung menjalankan validasi `tools/validate_asset_pr.py`:

```powershell
# Contoh 1: Memproses lembar grid 2x1 ke folder staging (aman, tidak menimpa assets/)
python tools/process_nano_banana_sheet.py --input scratch/raw_sheet.png --cols 2 --rows 1 --targets assets/sprites/npcs/merchant_pip.png assets/buildings/props/prop_market_spice_baskets.png --out-dir scratch/staged

# Contoh 2: Menulis langsung ke assets/ saat siap commit di cabang aset Anda
python tools/process_nano_banana_sheet.py --input scratch/raw_sheet.png --cols 2 --rows 1 --targets assets/sprites/npcs/merchant_pip.png assets/buildings/props/prop_market_spice_baskets.png --write-to-assets
```

Skrip pemroses bangunan lama di `tools/` juga tetap tersedia sebagai referensi:

| Cakupan Bangunan | Skrip Pemroses Prop / NPC | Skrip Tekstur |
| :--- | :--- | :--- |
| Umum / Lembar Nano Banana | `tools/process_nanobanana_assets.py` | `tools/unify_hd2d_texel_density.py` |
| `cottage_se` (Toko Roti) | `tools/process_otto_and_bakery_props.py` | `tools/generate_bakery_textures.py` |
| `market_hall` (Pasar Malam) | `tools/process_pip_and_market_props.py` | `tools/generate_market_textures.py` |
| `library` (Arsip Kerajaan) | `tools/process_aurelia_and_library_props.py` | `tools/generate_library_textures.py` |
| `noble_manor` (Rumah Bangsawan) | `tools/process_valerian_and_manor_props.py` | `tools/generate_manor_textures.py` |
| `blacksmith` (Pandai Besi) | `tools/process_borin_and_blacksmith_props.py` | `tools/generate_blacksmith_textures.py` |
| `tavern` (Moonlit Tankard) | `tools/process_bram_and_tavern_props.py` | `tools/generate_tavern_textures.py` |

Contoh menjalankan skrip pemroses (sesuaikan input path lembar Nano Banana di dalam skrip atau salin PNG hasil potongan manual langsung ke path manifest):
```powershell
python tools/process_nanobanana_assets.py
# atau jalankan skrip bangunan spesifik sesuai tabel di atas
```
> **Catatan:** Jangan menyimpan lembar mentah Nano Banana beresolusi besar (1024×1024) di dalam folder `assets/`. Taruh bahan mentah di luar repo atau di dalam folder `scratch/` (sudah dikecualikan `.gitignore`).

---

## 4. Verifikasi Wajib Sebelum Membuat Pull Request

Jalankan **ketiga perintah berikut** dari root proyek sebelum membuka PR. Seluruh pengujian wajib memakai `NOCTURNE_NO_SAVE=1` agar save game lokal tidak berubah.

### (1) Validator PR Aset Otomatis
Memeriksa kecocokan nama & ukuran terhadap `docs/asset_manifest.md`, memastikan tidak ada `.gd`/`.tscn` berubah, mengecek luma tepi sprite `60–100`, dan mengecek proporsi tinggi NPC terhadap Kuroha:
```powershell
python tools/validate_asset_pr.py --base feat/rombak-12-bangunan
```
Untuk menguji berkas tertentu secara langsung (misalnya sebelum commit):
```powershell
python tools/validate_asset_pr.py --files assets/sprites/npcs/merchant_pip.png assets/buildings/props/prop_market_spice_baskets.png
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

## 5. Format Wajib Pull Request

Setiap PR aset **wajib** memuat:
1. **Judul PR:** `[Aset/<cabang>] Ganti <jumlah> aset PIL ke Nano Banana (<nama bangunan/NPC>)`
2. **Target base branch:** `feat/rombak-12-bangunan`
3. **Daftar berkas yang diganti** (cocok dengan `docs/asset_manifest.md` + ukuran `WxH`).
4. **Screenshot Sebelum vs Sesudah** dari dalam game (hasil `tools/audit_master_qa.tscn` pada posisi kamera yang sama, malam hari, dengan Kuroha berdiri di dekat NPC/bangunan).
5. **Hasil tempelan output CLI** dari `tools/validate_asset_pr.py` dan `check_godot_project.py` (0 error, 0 warning).
6. **Konfirmasi checklist:** tidak ada `.gd`/`.tscn` berubah, tidak ada perubahan `nocturne_save.json`.

---

## 6. Contoh PR Dummy (Template Siap Pakai)

Berikut contoh teks Pull Request yang benar untuk mengganti 2 aset di cabang `aset/npc-sprites` (atau `aset/market-bakery`):

```markdown
### Judul PR
[Aset/npc-sprites] Ganti sprite PIL Merchant Pip & Librarian Aurelia ke Nano Banana

### Ringkasan
Mengganti 2 sprite NPC placeholder buatan skrip PIL dengan aset piksel-art Nano Banana yang mengikuti lembar gaya HD-2D Nocturne Seal (garis luar lembut luma 60–100, tinggi figur setara Kuroha 57 px dalam sel 64×64, 2 frame idle horizontal).

### Cabang & Cakupan
- **Source branch:** `aset/npc-sprites`
- **Target branch:** `feat/rombak-12-bangunan`
- **Folder tersentuh:** HANYA `assets/sprites/npcs/` (0 berkas `.gd`/`.tscn` berubah)

### Daftar Berkas yang Diganti
| Berkas | Ukuran | Bangunan | Luma Tepi | Rasio Tinggi vs Kuroha |
| :--- | :---: | :--- | :---: | :---: |
| `assets/sprites/npcs/merchant_pip.png` | `128x64` | `market_hall` | `78.4` (PASS) | `1.00x` (`57/57 px`, PASS) |
| `assets/sprites/npcs/librarian_aurelia.png` | `128x64` | `library` | `74.2` (PASS) | `0.98x` (`56/57 px`, PASS) |

### Screenshot Sebelum vs Sesudah (Kamera Seragam `audit_master_qa.tscn`)
| Sebelum (PIL) | Sesudah (Nano Banana) |
| :---: | :---: |
| ![Pip Sebelum](link_screenshot_before_market_hall.png) | ![Pip Sesudah](link_screenshot_after_market_hall.png) |
| ![Aurelia Sebelum](link_screenshot_before_library.png) | ![Aurelia Sesudah](link_screenshot_after_library.png) |

### Bukti Validasi Otomatis
- `python tools/validate_asset_pr.py --base feat/rombak-12-bangunan` -> **PASS (2/2 berkas lolos manifest, dimensi, scope folder, luma tepi 60–100, proporsi Kuroha)**
- `python .agent/skills/godot-nodes-scenes/scripts/check_godot_project.py .` -> **Summary: 0 errors, 0 warnings**
- `NOCTURNE_NO_SAVE=1 godot --path . res://tools/audit_master_qa.tscn --resolution 1280x720` -> **0 Godot errors, interior 60.0 FPS, dialog Pip & Aurelia OK**

### Checklist Wajib
- [x] Nama berkas & ukuran piksel 100% cocok dengan `docs/asset_manifest.md`
- [x] Tidak ada berkas `.gd`, `.tscn`, `.tres`, atau `project.godot` yang diubah
- [x] Tidak ada kunci API, `.env`, atau `nocturne_save.json` yang ikut ter-commit
- [x] Screenshot sebelum & sesudah diambil dari dalam game (`NOCTURNE_NO_SAVE=1`)
```
