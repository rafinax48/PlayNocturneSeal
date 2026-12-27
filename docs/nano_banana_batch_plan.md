# Rencana Batch & Standar Prompt Nano Banana — Nocturne Seal

Dokumen ini menetapkan **BLOK GAYA BAKU**, templat prompt per kategori, urutan batch kerja, dan perkiraan jumlah panggilan generasi (termasuk ulangan) untuk mengganti seluruh **130 aset PIL bangunan non-karakter** di [`docs/asset_manifest.md`](asset_manifest.md) pada **4 cabang kerja (0 overlap)**.

> **KARAKTER TERKUNCI:** Seluruh folder `assets/sprites/characters/` dan `assets/sprites/npcs/` **dikunci total berdasarkan folder**. Sprite player dan seluruh NPC **tidak** digenerasi ulang lewat Nano Banana; PR yang menyentuh kedua folder tersebut otomatis ditolak oleh `tools/validate_asset_pr.py`.

> **WAJIB BAGI SELURUH KONTRIBUTOR:** Setiap prompt yang dijalankan di Nano Banana **wajib menyertakan BLOK GAYA BAKU** di bawah ini agar seluruh prop, tanda, decal, dan tekstur menyatu konsisten dengan dunia HD-2D malam *Nocturne Seal* dan lolos `tools/validate_asset_pr.py`.

---

## 1. BLOK GAYA BAKU (Wajib Disalin ke Awal/Akhir Setiap Prompt)

Salin blok berikut secara utuh di setiap prompt generasi:

```text
[STYLE BLOCK — NOCTURNE SEAL HD-2D]
16-bit HD-2D dark medieval occult RPG pixel art (Octopath Traveler / classic JRPG style), proportioned to match the active locked character sprites (mc_cewe_sheet.png / mc_cowo_sheet.png and town NPCs: 56-57 px visible adult height = 1.47-1.50 m inside a 64x64 cell at 1.68 m world height).
Crisp pixel clusters, muted nocturnal medieval palette (warm dark wood, weathered stone, antique brass, dusty plum/teal/burgundy — NO neon saturation, NO pure white highlights).
Soft dark colored pixel outlines (muted warm charcoal, deep umber, or slate with edge luminance 45–100 — STRICTLY NO harsh pure black #000000 outlines < 35, NO white rim glow, NO anti-aliased blur, NO soft drop shadow, NO text unless specified).
Flat solid #FF00FF pure magenta background for clean chroma-key extraction (except seamless tileable textures).
Target export will be downscaled via Nearest Neighbor to exact manifest pixel size at 32 px/m texel density.
```

### Parameter Kunci yang Diperiksa Validator (`tools/validate_asset_pr.py`)
| Parameter | Standar Wajib | Sumber Referensi |
| :--- | :--- | :--- |
| Kunci Folder Karakter | **KARAKTER TERKUNCI** (0 perubahan pada `assets/sprites/characters/` & `assets/sprites/npcs/`) | `tools/validate_asset_pr.py` |
| Acuan Skala Prop | Mengacu tinggi figur dewasa aktif `1.47–1.50 m` (`56–57 px` dalam sel `64×64`) | `docs/CONTRIBUTING_ASET.md` |
| Luma Tepi Prop/Tanda/Decal | `45.0 – 100.0` (Rec.709, GAGAL KERAS `< 35.0`; N/A untuk tekstur opak) | `tools/validate_asset_pr.py` |
| Sisa Magenta Chroma Key | `0 piksel` (`alpha > 0`, `R>180, B>180, G<110` = FAIL) | `tools/validate_asset_pr.py` |
| Latar Ekstraksi | Solid datar `#FF00FF` (magenta murni, dihapus chroma key) | `tools/process_nano_banana_sheet.py` |
| Filter Downscale & Palet | `Nearest Neighbor`, kuantisasi `28–40` warna | `docs/asset_manifest.md` |

---

## 2. Templat Prompt per Kategori

### A. Templat Prop & Furnitur (`2×5` atau `2×4` Grid Sheet)
Kelompokkan 6–10 prop dari satu bangunan ke dalam 1 lembar grid rapi agar hemat kuota dan warna antar prop seragam:
```text
[PASTE BLOK GAYA BAKU]
Generate a clean <COLS>x<ROWS> grid sprite sheet of <N> medieval <NAMA BANGUNAN> props on a flat solid #FF00FF magenta background, evenly spaced in invisible cells with generous magenta padding (NO drawn grid lines, NO labels, NO numbers).
3/4 top-down HD-2D RPG perspective, bottom-aligned objects, subtle lived-in wear and asymmetry:
Row 1: (1) <prop 1>, (2) <prop 2>, (3) <prop 3>, ...
Row 2: (6) <prop 6>, (7) <prop 7>, ...
```
Pemrosesan:
```powershell
python tools/process_nano_banana_sheet.py --input scratch/raw_bakery_sheet.png --cols 5 --rows 2 --targets assets/buildings/props/prop_bakery_bread_basket.png ... --out-dir scratch/staged_bakery
```

### B. Templat Tanda & Plakat Bangunan (`sign_*.png`, `64×48` / `64×64` / `80×80`)
```text
[PASTE BLOK GAYA BAKU]
Generate ONE hanging medieval wrought-iron and carved oak shop signboard emblem on a flat solid #FF00FF magenta background (front-facing flat elevation, NO text letters, iconic clear silhouette readable at 64x64 pixels).
Emblem subject: <MIS. timbangan kuningan & lentera / buku terbuka / landasan pandai besi / tankard & bulan sabit>.
Weathered dark iron frame, subtle warm lantern-lit patina, soft dark colored outline (edge luma 45-100, no pure black < 35).
```

### C. Templat Tekstur Seamless (`64×64` / `128×128` — Dinding, Lantai, Atap, Pintu)
```text
[PASTE BLOK GAYA BAKU — GANTI BARIS MAGENTA DENGAN: "Edge-to-edge seamlessly tileable flat texture, NO border frame, NO perspective skew, uniform ambient lighting"]
Generate ONE seamlessly tileable 16-bit pixel-art <MATERIAL: batu / papan kayu / genteng / kain tenda> texture at 32 px/m density (approx. 0.5 m per stone/plank block, thin subtle mortar joints, zero thick black grid lines, subtle weathering & color variation across tiles).
Palette: <PALET BANGUNAN TERKAIT>.
```
*(Khusus `door_*.png`: gunakan proyeksi tampak depan tegak lurus tanpa perspektif, tidak perlu seamless, dimensi `64×64`.)*

---

## 3. Urutan Kerja & Estimasi Jumlah Generasi (Termasuk Ulangan)

Dengan mengelompokkan prop ke lembar grid (`2×5` / `2×4`), seluruh **130 berkas PIL non-karakter** hanya membutuhkan sekitar **31 panggilan dasar** — dengan faktor ulangan realistis **~1.4×**, total estimasi adalah **43–47 panggilan Nano Banana**:

| Urutan | Cabang Kerja | Pemilik | Jumlah Aset | Strategi Batch | Panggilan Dasar | Estimasi + Ulangan (~1.4×) |
| :---: | :--- | :--- | ---: | :--- | ---: | ---: |
| **1 (P1–P2)** | `aset/market-bakery` | Kontributor C | 32 | 2 sheet prop (2×5) + 2 sign + 9 tekstur/decal | 8 | **11–12** |
| **2 (P1–P2)** | `aset/blacksmith` | Kontributor A | 27 | 2 sheet prop (2×4) + 1 sign + 7 tekstur + 1 sheet api | 6 | **8–9** |
| **3 (P1–P2)** | `aset/tavern` | Kontributor B | 31 | 3 sheet prop (2×4) + 1 sign + 7 tekstur | 7 | **10–11** |
| **4 (P1–P2)** | `aset/library-manor` | Kontributor D | 40 | 3 sheet prop (2×5) + 3 sign + 12 tekstur | 10 | **14–15** |
| **Total** | **4 Cabang (0 Overlap)** | **4 Kontributor** | **130** | **Grid + satuan terkontrol** | **31** | **43–47** |

### Urutan Prioritas Eksekusi Saat Tahap 14A Dimulai
1. **Gelombang 1 — Aset P1 Tiap Cabang Bangunan:** `sign_*`, `door_*`, `tent_market_patchwork.png`, dan prop hero (`enhance_anvil`, `portrait_*`, `globe`, `dining_table_*`, `skewer_cart`).
2. **Gelombang 2 — Prop P2 & Tekstur Seamless P2:** Diproses bertahap per lembar grid menggunakan `tools/process_nano_banana_sheet.py`.
3. **Gelombang 3 — Decal & Api P3:** Diselesaikan terakhir sebelum QA gabungan akhir (`tools/audit_master_qa.tscn`).
