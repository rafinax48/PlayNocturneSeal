# Rencana Batch & Standar Prompt Nano Banana — Nocturne Seal

Dokumen ini menetapkan **BLOK GAYA BAKU**, templat prompt per kategori, urutan batch kerja, perkiraan jumlah panggilan generasi (termasuk ulangan), serta aturan pembagian kerja untuk mengganti seluruh **135 aset PIL** di [`docs/asset_manifest.md`](asset_manifest.md).

> **WAJIB BAGI SELURUH KONTRIBUTOR:** Setiap prompt yang dijalankan di Nano Banana **wajib menyertakan BLOK GAYA BAKU** di bawah ini agar seluruh sprite, prop, tanda, dan tekstur menyatu konsisten dengan dunia HD-2D malam *Nocturne Seal* dan lolos `tools/validate_asset_pr.py`.

---

## 1. BLOK GAYA BAKU (Wajib Disalin ke Awal/Akhir Setiap Prompt)

Salin blok berikut secara utuh di setiap prompt generasi:

```text
[STYLE BLOCK — NOCTURNE SEAL HD-2D]
16-bit HD-2D dark medieval occult RPG pixel art (Octopath Traveler / classic JRPG style), matching reference sprites Kuroha (57 px visible height = 1.50 m inside 64x64 cell), Botanist Nona (edge luma ~78), and Baker Otto (edge luma ~96).
Crisp pixel clusters, muted nocturnal medieval palette (warm dark wood, weathered stone, antique brass, dusty plum/teal/burgundy — NO neon saturation, NO pure white highlights).
Soft dark colored pixel outlines (muted warm charcoal, deep umber, or slate with edge luminance 60–100 — STRICTLY NO harsh pure black #000000 outlines, NO white rim glow, NO anti-aliased blur, NO soft drop shadow, NO text unless specified).
Flat solid #FF00FF pure magenta background for clean chroma-key extraction (except seamless tileable textures).
Target export will be downscaled via Nearest Neighbor to exact manifest pixel size at 32 px/m texel density.
```

### Parameter Kunci yang Diperiksa Validator (`tools/validate_asset_pr.py`)
| Parameter | Standar Wajib | Sumber Referensi |
| :--- | :--- | :--- |
| Referensi Tinggi NPC | `57 px` terlihat (`= 1.50 m`) dalam sel `64×64` (`0.90×–1.08×` Kuroha) | `assets/sprites/characters/kuroha_sheet.png` |
| Lebar Maks NPC (1 frame) | `<= 49 px` (`<= 1.45×` Kuroha `34 px`) | `kuroha_sheet.png` frame 0 |
| Luma Tepi Sprite | `60.0 – 100.0` (Rec.709, piksel batas transparan) | Nona (`77.7`), Otto (`95.9`), Mira (`85.5`) |
| Latar Ekstraksi | Solid datar `#FF00FF` (magenta murni, dihapus chroma key) | `tools/process_nano_banana_sheet.py` |
| Filter Downscale & Palet | `Nearest Neighbor`, kuantisasi `28–40` warna | `docs/asset_manifest.md` |

---

## 2. Templat Prompt per Kategori

### A. Templat Sprite NPC (`128×64` px — 2 Frame Idle Horizontal `64×64`)
> **ATURAN WAJIB SERAGAM:** Seluruh **5 sprite NPC** (`merchant_pip`, `librarian_aurelia`, `lord_valerian`, `borin_blacksmith`, `innkeeper_bram`) **WAJIB dikerjakan oleh SATU orang saja** pada cabang `aset/npc-sprites` menggunakan satu rangkaian sesi referensi yang sama agar proporsi kepala, tinggi badan, mata, dan ketebalan garis luar 100% seragam dengan Kuroha, Nona, dan Otto.

```text
[PASTE BLOK GAYA BAKU]
Generate ONE 2-frame horizontal idle RPG NPC sprite sheet (left frame: neutral standing idle; right frame: subtle 1-pixel breathing shift), front-facing 3/4 view, centered feet-aligned, matching exact head-to-body ratio of a 57 px tall character in a 64x64 cell.
Character: <NAMA & DESKRIPSI PAKAIAN/ATRIBUT SPESIFIK DARI TODO.md>.
Background: strictly flat solid #FF00FF magenta, zero ground shadow, zero border box.
```
Pemrosesan setelah generasi:
```powershell
python tools/process_nano_banana_sheet.py --input scratch/raw_pip.png --cols 1 --rows 1 --two-frame-npc --targets assets/sprites/npcs/merchant_pip.png --out-dir scratch/staged_npc
```

### B. Templat Prop & Furnitur (`2×5` atau `2×3` Grid Sheet)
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

### C. Templat Tanda & Plakat Bangunan (`sign_*.png`, `64×48` / `64×64` / `80×80`)
```text
[PASTE BLOK GAYA BAKU]
Generate ONE hanging medieval wrought-iron and carved oak shop signboard emblem on a flat solid #FF00FF magenta background (front-facing flat elevation, NO text letters, iconic clear silhouette readable at 64x64 pixels).
Emblem subject: <MIS. timbangan kuningan & lentera / buku terbuka / landasan pandai besi / tankard & bulan sabit>.
Weathered dark iron frame, subtle warm lantern-lit patina, soft dark colored outline (edge luma 60-100).
```

### D. Templat Tekstur Seamless (`64×64` / `128×128` — Dinding, Lantai, Atap, Pintu)
```text
[PASTE BLOK GAYA BAKU — GANTI BARIS MAGENTA DENGAN: "Edge-to-edge seamlessly tileable flat texture, NO border frame, NO perspective skew, uniform ambient lighting"]
Generate ONE seamlessly tileable 16-bit pixel-art <MATERIAL: batu / papan kayu / genteng / kain tenda> texture at 32 px/m density (approx. 0.5 m per stone/plank block, thin subtle mortar joints, zero thick black grid lines, subtle weathering & color variation across tiles).
Palette: <PALET BANGUNAN TERKAIT>.
```
*(Khusus `door_*.png`: gunakan proyeksi tampak depan tegak lurus tanpa perspektif, tidak perlu seamless, dimensi `64×64`.)*

---

## 3. Urutan Kerja & Estimasi Jumlah Generasi (Termasuk Ulangan)

Dengan mengelompokkan prop ke lembar grid (`2×5` / `2×4`), seluruh **135 berkas PIL** hanya membutuhkan sekitar **27 panggilan dasar** — dengan asumsi faktor ulangan realistis **~1.4×** (35–45% perlu 1× regenerasi karena warna/proporsi/luma tepi), total estimasi hanya **38–42 panggilan Nano Banana**:

| Urutan | Cabang Kerja | Pemilik | Jumlah Aset | Strategi Batch | Panggilan Dasar | Estimasi + Ulangan (~1.4×) |
| :---: | :--- | :--- | ---: | :--- | ---: | ---: |
| **1 (P1)** | `aset/npc-sprites` | **1 orang khusus** | 5 | 1 panggilan/NPC (terkontrol ketat) | 5 | **7–8** |
| **2 (P1–P2)** | `aset/market-bakery` | Kontributor C | 32 | 2 sheet prop (2×5) + 2 sign + 9 tekstur/decal | 8 | **11–12** |
| **3 (P1–P2)** | `aset/blacksmith` | Kontributor A | 27 | 2 sheet prop (2×4) + 1 sign + 7 tekstur + 1 sheet api | 6 | **8–9** |
| **4 (P1–P2)** | `aset/tavern` | Kontributor B | 31 | 3 sheet prop (2×4) + 1 sign + 7 tekstur | 7 | **10–11** |
| **5 (P1–P2)** | `aset/library-manor` | Kontributor D | 40 | 3 sheet prop (2×5) + 3 sign + 12 tekstur | 10 | **14–15** |
| **Total** | **5 Cabang (0 Overlap)** | **4 Kontributor** | **135** | **Grid + satuan terkontrol** | **36** | **50–55** |

### Urutan Prioritas Eksekusi Saat Tahap 14A Dimulai
1. **Gelombang 1 — 5 Sprite NPC (`aset/npc-sprites`, 1 orang saja):** Diselesaikan dan disetujui lebih dulu sebagai patokan gaya & skala seluruh kota.
2. **Gelombang 2 — Aset P1 Tiap Cabang Bangunan:** `sign_*`, `door_*`, `tent_market_patchwork.png`, dan prop hero (`enhance_anvil`, `portrait_*`, `globe`, `dining_table_*`, `skewer_cart`).
3. **Gelombang 3 — Prop P2 & Tekstur Seamless P2:** Diproses bertahap per lembar grid menggunakan `tools/process_nano_banana_sheet.py`.
4. **Gelombang 4 — Decal & Api P3:** Diselesaikan terakhir sebelum QA gabungan akhir (`tools/audit_master_qa.tscn`).
