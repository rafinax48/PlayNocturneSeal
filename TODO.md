# TODO — Rombak 12 Bangunan (Nocturne Seal)

## Utang Polesan Tahap 1 — Adventurer's Guild Hall
*(Wajib dikerjakan sebelum rombakan 12 bangunan dinyatakan selesai)*

- [x] **(a) Bentuk api perapian interior (`scenes/buildings/guild_hall/guild_hall_interior.gd`)**:
  - Selesai diganti ke komponen bersama `LayeredOrganicFlame` (`scenes/buildings/_shared/layered_organic_flame.gd`) dengan 3 lapis lidah api piksel organik bernapas dan alas bara api berpendar.
- [x] **(b) Skala sisik genteng biru slate eksterior (`scenes/buildings/guild_hall/guild_hall_exterior.gd` / `assets/buildings/textures/roof_slate_blue.png`)**:
  - Sisik genteng pada atap Guild Hall saat ini masih terlihat terlalu besar.
  - Perlu diperhalus/diperkecil skalanya agar sisik genteng lebih rapat, detail, dan sesuai skala `32 px/m`.

## Utang Polesan Tahap 2 — Pondok Botani Nona (`cottage_sw`)
*(Wajib dikerjakan sebelum rombakan 12 bangunan dinyatakan selesai)*

- [x] **(a) Skala UV sirap Pondok Botani (`scenes/buildings/pondok_botani/pondok_botani_exterior.gd`)**:
  - Skala sisik sirap pada atap pondok masih perlu dirapikan agar lebih halus dan rapat di `32 px/m`.
- [x] **(b) Ukuran batu lantai rumah kaca (`scenes/buildings/pondok_botani/pondok_botani_interior.gd`)**:
  - Pola batu lantai pada sayap rumah kaca masih terlihat terlalu besar dibanding skala karakter dan perabot.
- [x] **(c) Cahaya rumah kaca dari luar (`scenes/buildings/pondok_botani/pondok_botani_exterior.gd`)**:
  - Pendar cahaya hangat dari dalam rumah kaca belum cukup terasa menembus kaca saat dilihat dari luar malam hari.
- [x] **(d) Posisi label pintu (`scenes/buildings/pondok_botani/pondok_botani_exterior.gd` / `pondok_botani_interior.gd`)**:
  - Posisi `Label3D` pintu keluar/masuk perlu disejajarkan lebih presisi tepat di area pintu tanpa bertabrakan dengan elemen sekitar.

## Utang Polesan Tahap 3 — Rumah Kerajinan Mira (`house_sw`)
*(Wajib dikerjakan sebelum rombakan 12 bangunan dinyatakan selesai)*

- [x] **(a) Genteng eksterior terlalu gelap di malam hari (`scenes/buildings/house_sw/house_sw_exterior.gd` / `assets/buildings/textures/roof_clay_terracotta.png`)**:
  - Genteng terakota pada atap Rumah Kerajinan tampak terlalu gelap di pencahayaan malam kota; perlu dinaikkan keterbacaan/kontras sisiknya tanpa membuat silau.

## Utang Polesan Tahap 4 — Royal Armory (`armory`)
*(Wajib dikerjakan sebelum rombakan 12 bangunan dinyatakan selesai)*

- [x] **(a) Label pintu armory menutupi lambang (`scenes/buildings/armory/armory_exterior.gd` / `entities/npcs/kingdom_npc_3d.gd`)**:
  - Saat pemain berada di dekat pintu luar, `Label3D` (`[E] Masuk · Royal Armory`) menumpuk di atas lambang perisai; perlu penyesuaian ketinggian/offset label atau lambang.
- [x] **(b) Dinding luar dan lantai dalam terlalu biru (`assets/buildings/textures/stone_armory_ashlar.png` / `floor_armory_flagstone.png` / tint material)**:
  - Tone batu dinding luar dan lantai batu dalam condong terlalu kebiruan; perlu dinetralkan ke abu-abu batu tua hangus hangat/gelap agar selaras dengan palet kota.
- [x] **(c) Lantai kayu terlalu merah-oranye (`scenes/buildings/armory/armory_interior.gd`)**:
  - Dek lantai kayu di sisi kiri dan kanan interior masih tampak terlalu merah-oranye mencolok; perlu digelapkan dan diredam saturasinya.
- [x] **(d) Karpet kebesaran (`scenes/buildings/armory/armory_interior.gd`)**:
  - Hamparan karpet merah jalur masuk tengah terlihat terlalu lebar dan memanjang mendominasi lantai batu.
- [x] **(e) Gerigi kurang tinggi (`scenes/buildings/armory/armory_exterior.gd`)**:
  - Merlon/gerigi parapet atap datar benteng perlu ditinggikan sedikit agar siluet bentengnya terbaca lebih tegas.
- [x] **(f) Polesan anti-slop (`scenes/buildings/armory/armory_exterior.gd` & `armory_interior.gd`)**:
  - Selesai Tahap 15A: 3 rak senjata berbeda (pedang, kapak/palu perang, pedang pendek/buckler), busur di kait kayu dinding, perisai/tombak asimetris, tanda pemakaian & streaks transparan.

## Utang Polesan Tahap 5 — Alchemist Apothecary (`apothecary`)
*(Wajib dikerjakan sebelum rombakan 12 bangunan dinyatakan selesai)*

- [x] **(a) Atap apothecary terlalu terang/jenuh (`scenes/buildings/apothecary/apothecary_exterior.gd` / `assets/buildings/textures/roof_purple_scales.png`)**:
  - Gelapkan dan turunkan saturasi atap kerucut ke warna plum tua yang selaras dengan suasana malam kota.
- [x] **(b) Label menutupi pintu (`scenes/buildings/apothecary/apothecary_exterior.gd`)**:
  - Sesuaikan posisi `Label3D` pintu agar tidak menimpa daun pintu maupun jendela/atap.
- [x] **(c) Menara kurang tinggi (`scenes/buildings/apothecary/apothecary_exterior.gd`)**:
  - Tinggikan proporsi menara agar siluet menara alchemist lebih ramping dan menjulang.
- [x] **(d) Cerobong bengkok dan asap hilang (`scenes/buildings/apothecary/apothecary_exterior.gd`)**:
  - Perjelas siluet cerobong bengkok agar tidak tenggelam di belakang atap serta tambahkan efek kepulan asap tipis.
- [x] **(e) Dinding batu interior buram/terlalu hijau (`scenes/buildings/apothecary/apothecary_interior.gd` / `assets/buildings/textures/stone_apothecary_tower.png`)**:
  - Pertajam detail batu dinding interior dan netralkan nuansa kehijauannya.
- [x] **(f) Dua rak samping depan terlihat miring (`scenes/buildings/apothecary/apothecary_interior.gd`)**:
  - Rapikan orientasi dan penempatan dua rak samping depan (barat & timur) agar tidak tampak janggal terhadap kamera.

## Utang Polesan Tahap 6 — Rumah Ksatria Sir Rowan (`house_se`)
*(Wajib dikerjakan sebelum rombakan 12 bangunan dinyatakan selesai)*

- [x] **(a) Dinding batu interior terlalu besar dan buram (`scenes/buildings/house_se/house_se_interior.gd` / `assets/buildings/textures/stone_knight_warm_gray.png`)**:
  - Skala batu dinding bagian dalam tampak terlalu besar dan agak buram; perlu diperhalus ke kepadatan batu `32 px/m` yang lebih tajam.
- [x] **(b) Lantai interior terlalu gelap (`scenes/buildings/house_se/house_se_interior.gd` / `assets/buildings/textures/floor_knight_stone.png` / `wood_knight_planks.png`)**:
  - Warna lantai batu dan papan kayu bagian dalam terlalu gelap; perlu dinaikkan keterbacaannya agar tekstur ubin dan bekas latihan terlihat jelas.

## Utang Polesan Audit Pintu 12 Bangunan
*(Wajib dikerjakan sebelum rombakan 12 bangunan dinyatakan selesai)*

- [x] **(a) Label menutupi pintu `house_se` dan `apothecary` (`scenes/buildings/house_se/house_se_exterior.gd` & `scenes/buildings/apothecary/apothecary_exterior.gd`)**:
  - Sesuaikan posisi/offset `Label3D` agar saat Kuroha berada dekat pintu, teks tidak menimpa daun pintu sama sekali.
- [x] **(b) Variasikan warna dan bentuk pintu antar bangunan (`scenes/buildings/*`)**:
  - Pastikan warna kayu/besi, bentuk kusen (lengkung, persegi, ganda, tunggal), dan detail panel pintu bervariasi nyata antar bangunan agar tidak terasa seragam.
- [x] **(c) Pintu `house_se` diperbesar sedikit (`scenes/buildings/house_se/house_se_exterior.gd`)**:
  - Perbesar sedikit lebar dan tinggi daun pintu Rumah Ksatria Sir Rowan agar proporsinya lebih megah dan sebanding dengan fasad dua lantai.

## Utang Polesan Tahap 7 — Toko Roti Malam Ottilie (`cottage_se`)
*(Wajib dikerjakan sebelum rombakan 12 bangunan dinyatakan selesai)*

- [ ] **(a) Lantai dan dinding samping interior `cottage_se` terlalu gelap (`scenes/buildings/cottage_se/cottage_se_interior.gd`)**:
  - Naikkan keterbacaan lantai papan kayu/batu dan dinding samping gelap agar detail ruangan tetap jelas tanpa menghilangkan suasana hangat malam.
- [x] **(b) Oven terlalu jenuh dan bersegi (`scenes/buildings/cottage_se/cottage_se_interior.gd`)**:
  - Kurangi kejenuhan merah bata oven serta haluskan segmen kubah oven bata interior agar siluet kubahnya lebih membulat alami. *(Selesai Tahap 13D-2: kubah 16-segmen × 7-ring dalam 1 ArrayMesh halus + tint bata terakota teredam).*
- [x] **(c) Pintu eksterior terlalu ramai (`scenes/buildings/cottage_se/cottage_se_exterior.gd`)**:
  - Sederhanakan ornamen di sekitar/atas pintu eksterior (pita, paku, dan susunan batu lengkung) agar pintu lebih rapi dan tidak penuh sesak. *(Selesai Tahap 13D-2: hapus 13 paku perak & ringkas lengkung batu ke 3 batu ambang rapi).*
- [x] **(d) 9 prop `cottage_se` dibuat ulang dengan Nano Banana setelah kuota kembali (`assets/buildings/props/sign_bakery_wheat_bread.png`, `prop_bakery_*.png`)**:
  - Selesai di cabang `aset/market-bakery` & terintegrasi penuh (130/130) di `feat/rombak-12-bangunan`.

## Utang Polesan Tahap 8 — Night Market Hall (`market_hall`)
*(Wajib dikerjakan sebelum rombakan 12 bangunan dinyatakan selesai)*

- [x] **(a) 10 prop `market_hall` dibuat ulang dengan Nano Banana saat kuota kembali (`assets/buildings/props/sign_market_scale_lantern.png`, `assets/buildings/props/prop_market_*.png`)**:
  - Selesai di cabang `aset/market-bakery` & terintegrasi penuh (130/130) di `feat/rombak-12-bangunan`. *(Bagian sprite NPC Pip **DITUTUP** — diganti paket karakter terkunci `assets/sprites/npcs/market_merchant.png`).*
- [x] **(b) Lantai interior terlalu besar dan bergaris hitam (`scenes/buildings/market_hall/market_hall_interior.gd` / `assets/buildings/textures/floor_market_cobble_worn.png`)**:
  - Perkecil skala ubin batu lantai dan perhalus celah/garis mortar hitam agar tidak tampak terlalu kontras dan kasar. *(Selesai Tahap 13D-2: skala ubin ~0,5 m & mortar gelap diperhalus tanpa grid hitam).*
- [x] **(c) Pulau rempah tengah kecil dan rendah (`scenes/buildings/market_hall/market_hall_interior.gd`)**:
  - Perbesar dan tinggikan sedikit proporsi pulau lapak rempah tengah agar lebih berisi sebagai titik fokus ruangan tanpa menghalangi Pip. *(Selesai Tahap 13D-2: diperbesar ke 3,64×1,66 m + tingkat atas & gantry lampion).*
- [x] **(d) Peti pojok terlihat datar (`scenes/buildings/market_hall/market_hall_interior.gd` / `assets/buildings/props/prop_market_crates_stack.png`)**:
  - Perkuat volume/perspektif 3/4 tumpukan peti dagangan di pojok ruangan (atau kombinasikan mesh peti bertekstur) agar tidak tampak seperti tempelan datar. *(Selesai Tahap 13D-2: tumpukan peti 3D berbingkai kayu & pita besi di kedua pojok depan).*
- [x] **(e) Pola atap tenda terlalu teratur (`scenes/buildings/market_hall/market_hall_exterior.gd` / `assets/buildings/textures/tent_market_patchwork.png`)**:
  - Selesai Tahap 15A: 4 tambalan kain bertekstur (olive/rust/ochre), lapis tengah geser asimetris, 1 panel valance kiri miring, lilitan tali/besi tiang. *(Tekstur kain penuh versi Nano Banana tetap tercatat di daftar ganti aset di bawah).*

### Tahap 9 — Arsip Kerajaan (`library`, selesai; utang dicatat, belum dikerjakan)
- **Utang Eksterior (Tahap 9A — dikerjakan saat fase polesan akhir)**:
  - [x] `(a)` Pintu mahoni eksterior terlalu oranye (gelapkan/dinginkan sedikit). *(Selesai Tahap 13B).*
  - [x] `(b)` Label pintu menutupi sebagian *entablature*. *(Selesai Tahap 13B).*
  - [x] `(c)` Kubah kecil — perbesar radius agar siluet lebih megah. *(Selesai Tahap 13D-2: radius drum 1,38→1,62 m & kubah 1,40→1,66 m, puncak tetap 5,60 m ≤ 5,62 m).*
  - [x] `(d)` Fasad gading perlu tanda aus (*weathering*, noda air, lumut halus di plinth). *(Selesai Tahap 15A: noda jelaga/hujan transparan di entablature, 1 anak tangga depan retak halus, sulur ivy malam di sisi barat).*
- **Utang Interior & Sprite (Tahap 9B — dikerjakan saat fase polesan akhir)**:
  - [x] `(e)` ~~Proporsi sprite Aurelia (sedikit lebih lebar dari Kuroha — rapikan proporsi).~~ **DITUTUP** *(folder karakter dikunci; memakai paket karakter baru `assets/sprites/npcs/librarian_boy.png`).*
  - [x] `(f)` Cornice atas dinding utara interior sedikit terpotong di tepi atas layar. *(Selesai Tahap 13D-2: WALL_H 3,12→2,94 m & look_offset.y 2,38→2,00).*
  - [x] `(g)` Bola dunia (*globe*) dipoles ulang agar lebih menyatu dengan pencahayaan ruang. *(Selesai Tahap 13D-2: diberi alas kayu 3D & bayangan kontak agar tidak melayang).*

### Tahap 10 — Rumah Bangsawan (`noble_manor`, selesai; utang dicatat, belum dikerjakan)
- **Utang Polesan Ringan (dikerjakan saat fase polesan akhir)**:
  - [x] `(a)` ~~Skala sprite Lord Valerian — cek dan selaraskan tinggi/lebar terhadap Kuroha.~~ **DITUTUP** *(folder karakter dikunci; memakai paket karakter baru `assets/sprites/npcs/noble_elder.png`).*
  - [x] `(b)` Potret Lord di dinding barat-utara sedikit tertutup panel HUD kiri atas. *(Selesai Tahap 13D-2: dipindah ke dinding tengah-utara yang bersih).*
  - [x] `(c)` Lampu gantung berada di jalur pandang atas bufet perak. *(Selesai Tahap 13D-2: lampu gantung digeser maju ke atas meja makan, bufet perak bersih terbaca).*
  - [x] `(d)` Cek keterbacaan permadani dinding dan detail bufet perak. *(Selesai Tahap 13D-2: permadani diturunkan & digeser bebas HUD; bufet perak diperjelas).*
  - [x] `(e)` Separuh depan aula di sisi kiri masih terasa kosong. *(Selesai Tahap 13D-2: diisi sudut duduk dari prop manor yang sudah ada).*

### Tahap 11 — Bengkel Pandai Besi (`blacksmith`, selesai; utang dicatat, belum dikerjakan)
- **Utang Polesan Ringan (dikerjakan saat fase polesan akhir)**:
  - [x] `(a)` Pintu eksterior terlalu pucat keabuan — butuh ek cokelat hangat. *(Selesai Tahap 13B).*
  - [x] `(b)` Interior masih terasa lapang dan prop kecil/renggang. *(Selesai Tahap 13D-2: prop separuh depan diperbesar & dirapatkan dengan prop bengkel yang ada).*
  - [x] `(c)` Setengah-dinding terbaca seperti papan berdiri sendiri. *(Selesai Tahap 13D-2: disambungkan ke dinding selatan & tiang-balok struktural ke dinding barat).*
  - [x] `(d)` Cek keterbacaan debu arang di lantai. *(Selesai Tahap 13D-2: noda arang digelapkan + potongan arang 3D matte tersebar di sekitar tungku & lantai).*

### Tahap 12 — The Moonlit Tankard (`tavern`, selesai; utang dicatat, belum dikerjakan)
- **Utang Polesan Ringan (dikerjakan saat fase polesan akhir)**:
  - [x] `(a)` Papan nama besar sisi barat terlalu kecil — perbesar sedikit agar lebih megah terbaca dari jalan. *(Selesai Tahap 13D-2: diperbesar ~1,5× dari 0,98 m ke 1,48 m, bebas dari label).*
  - [x] `(b)` Label pintu menumpuk di balok *jetty* — rapikan ketinggian/posisi agar bersih di bidang plester/atap. *(Selesai Tahap 13B).*
  - [x] `(c)` Pojok kiri-bawah interior masih terasa kosong. *(Selesai Tahap 13D-2: diisi tong bir, koper, & pot herba tavern yang sudah ada).*

## Utang Audit 13A Sprite NPC — DITUTUP
*(Seluruh utang audit 13A yang menyangkut sprite NPC resmi **DITUTUP** dan tidak dikerjakan lagi karena paket karakter baru sudah di-commit & dikunci berdasarkan folder `assets/sprites/characters/` dan `assets/sprites/npcs/`)*

- [x] **Rasio tinggi/lebar sprite NPC terhadap karakter pemain** — **DITUTUP** (seluruh 20 NPC dewasa aktif seragam `56–57 px = 1.47–1.50 m` terhadap MC `56 px = 1.47 m`; 3 NPC anak `50 px = 0.92 m`).
- [x] **Luma tepi sprite NPC** — **DITUTUP** (aturan validasi luma/tinggi/lebar NPC dihapus dari `tools/validate_asset_pr.py`).
- [x] **Gaya garis luar sprite NPC** — **DITUTUP** (seluruh NPC aktif kini satu paket gaya seragam dari commit karakter terbaru).
- [x] **5 sprite NPC buatan skrip PIL** (`merchant_pip.png`, `librarian_aurelia.png`, `lord_valerian.png`, `borin_blacksmith.png`, `innkeeper_bram.png`) — **DITUTUP** & dihapus dari `docs/asset_manifest.md` (total manifest turun dari 135 ke **130 aset bangunan non-karakter**).

## TAHAP GANTI ASET NANO BANANA — SELESAI (130/130 Terintegrasi di `feat/rombak-12-bangunan`)
*(Seluruh 130 aset bangunan non-karakter dari 4 cabang `aset/blacksmith` [27], `aset/tavern` [31], `aset/market-bakery` [32], dan `aset/library-manor` [40] telah selesai, lolos `validate_asset_pr.py` 130/130 PASS, dan tergabung dengan 0 konflik ke `feat/rombak-12-bangunan`; 5 sprite NPC lama berstatus DITUTUP karena folder karakter terkunci. Rincian daftar lengkap tetap tercatat di `docs/asset_manifest.md`.)*

- [x] **Cabang `aset/blacksmith` (27/27 aset):** `blacksmith` (23) + 4 lapisan api bersama (`flame_*`).
- [x] **Cabang `aset/tavern` (31/31 aset):** `tavern` (24 prop/decal + 7 tekstur).
- [x] **Cabang `aset/market-bakery` (32/32 aset):** `cottage_se` (16) + `market_hall` (14) + `door_apothecary_oak_arched.png` + `stone_knight_exterior.png`.
- [x] **Cabang `aset/library-manor` (40/40 aset):** `library` (20) + `noble_manor` (20).
- [x] **Tahap 16A–16C-2 — Objek Jalanan 3D & Air Mancur Mengalir (`feat/objek-jalan-3d` -> merge `--no-ff` ke `feat/rombak-12-bangunan`):** Lampu jalan 3D ×9, Bangku 3D ×4, Pohon malam Opsi 1 ×12, Air Mancur Bulan mengalir `r = 0.78 m`, Meja & kursi plaza 3D ×4, Lapak pasar 3D ×4, Tong & peti tematik 3D ×13, Gerobak dagang roda jari-jari 3D ×2, Pagar/langkan teras 8 bentang, Super-Atlas `256×256` & per-lot cell merge (`micro` + `contact_shadow`).
- [x] **Tahap 17B–17D — Jalanan Berzona, Portal 3D, Kanal Sungai, Tembok Batas + Gerbang Selatan, 4 Penjaga Inti & Suasana Angin (`feat/suasana-batas-kota`):**
  - 4 ubin paving hangat + curb miring `0,56 m`, decal tanah 2×2, langit malam statis tanpa `TIME` (`0.00 ms` rebake), latar Citadel & Bulan piksel, rok lahan luar penutup void.
  - Portal 3D Gotik-Rune (`DungeonGate`, `-7 DC`, `0` lampu baru), kanal sungai penuh pengganti `RetainingWall` + 3 jembatan tangga + 2 sluice air mancur + gorong-gorong Barat/Timur rapat tanpa celah void.
  - Tembok benteng 4 sisi (digabung per sisi, collider `<= 10 m`), Gerbang Selatan tertutup lolos uji garis pandang, 4 penjaga inti G1–G4 (`Sir Gareth`, `Sir Aldwin`, `Warden Cedric`, `Warden Roland`) + rim shader tanpa mengubah `royal_guard.png`.
  - Penghematan anggaran DC (`TownGroundGlowPools`, `TownLampHalosMM`, `GroundMistMultiMesh`, merge dinding & rampart -> ~370 DC rata-rata kota, `<= 390`).
  - Tahap 17D Opsi B (suasana): `WindDustMultiMesh` (92 kuad, `+1 DC`), `WindLeavesMultiMesh` (46 kuad daun teal/emas, `+1 DC`), `FirefliesMultiMesh` diperluas ke kanal & pohon (52 instans, `+0 DC`), `foliage_wind_sway.gdshader` (`+0 DC`), dan `cloth_banner_sway.gdshader` pada panji benteng/gerbang/Armory/Guild Hall & awning Bakery (`+0 DC`). Tanpa `GPUParticles3D`, tanpa `OmniLight3D` baru (tetap 24), shadow `OFF`.

## Standar Wajib Bangunan & Objek Jalanan 3D
- **Skala UV atap & material harus benar sejak awal (`32 px/m`, `Nearest`)**: Tidak boleh menunggu tahap polesan untuk ukuran genteng/sirap dan batu lantai.
- **Tekstur Berulang vs Nano Banana:** Tekstur berulang (*seamless tiling*) **wajib prosedural seamless lulus uji tegel 3×3**; **Nano Banana HANYA untuk elemen non-berulang** (prop, tanda, panel pintu, rumpun daun, dan panel aksen Super-Atlas).
- **KARAKTER TERKUNCI (`assets/sprites/characters/` & `assets/sprites/npcs/`)**: Seluruh folder karakter pemain dan NPC dikunci berdasarkan folder dan tidak boleh diubah, ditambah, atau dihapus oleh PR aset (otomatis ditolak `tools/validate_asset_pr.py`).
- **Anti-slop wajib sejak konsep**: Sertakan tanda pemakaian (soot/wear/moss/clutter) dan sedikit asimetri alami sejak konsep agar bangunan dan jalanan terasa hidup.
- **Pintu wajib terstandar & lolos audit visual**: Bangunan `tavern`, `blacksmith`, `market_hall`, `noble_manor`, `library`, dan `cottage_se` wajib memakai `BuildingStandards.build_standard_door_assembly`.

## Catatan Utang Pasca-Tahap 13B–13C
- [x] Batas 8 `OmniLight3D`/mesh di `gl_compatibility` (tercapai 0 mesh > 8, 0 swap jalan 3×).
- [x] Offset label `y/z` eksplisit 12/12 bangunan, kontras pintu `house_sw` & `armory`, warna pintu `blacksmith` (ek hangat) & `library` (mahoni gelap dingin).
- [x] Optimasi performa Tahap 13C (bayangan 2 cascade, `BuildingPerfOptimizer` batching, MultiMesh kunang-kunang, `micro` shadow OFF & contact shadow per sel jalanan 3D -> rata-rata kota ~386–387 DC).
- [ ] **Minor 13B:** Eksterior `armory` (`z_vs_13a = -1.06`, luma tengah `39.1`) sedikit lebih gelap dibanding rata-rata kota — opsional tinjauan ringan bila diperlukan.

## Catatan Polesan Kode Akhir (Dari Review Tahap 14A — Selesai Dikerjakan)
- [x] **`tavern` eksterior (`sign_tavern_moonlit_tankard`):** `modulate` dinaikkan (`1.24, 1.20, 1.12`) dan ukuran `1.48 -> 1.56 m` di `tavern_exterior.gd` agar keterbacaan setara versi PIL.
- [x] **`tavern` interior (`prop_tavern_bottle_shelf` & `decal_tavern_ale_spill`):** `prop_tavern_bottle_shelf` dilebarkan `1.26x` di relung belakang bar dan opasitas `decal_tavern_ale_spill` diturunkan (`0.62 -> 0.30`, `0.50 -> 0.24`) agar serat papan ek tetap terbaca.
- [x] **`blacksmith` interior (`prop_forge_tool_rack`):** diluruskan menghadap kamera di dinding batu utara (`x = 1.88, y = 1.76, z = -3.86`, `rotation = 0 deg`).
- [x] **Verifikasi langsung nyala api `cottage_se` (oven) & `house_se` (obor/lentera):** diverifikasi langsung di dalam game pada sesi cabang `aset/market-bakery`.
- [x] **`house_se` interior (luma `75.1`, batas `<= 75`):** tint lantai sedikit diredam di `house_se_interior.gd` sehingga luma turun ke `69.0` (`< 75`).
- [x] **`armory` interior (luma `38.6`):** dinaikkan ke `47.5` lewat tint material & 3 `OmniLight3D` eksisting (0 lampu baru).
- [x] **`noble_manor` interior (`prop_manor_table_feast`):** ditata ulang menjadi 1 piring jamuan utama di tengah taplak meja makan (bebas lampu gantung).

## UTANG TERBUKA TERSISA (Pasca-Merge Tahap 16)
- [ ] **Performa Kota `52,6 FPS` (audit 03:54 WIB, aplikasi latar aktif):** Tercatat rata-rata 4 titik kota `52,6 FPS` (min `39,3 FPS`, `392` DC) saat `brave`, `RobloxPlayerBeta`, dan `MsMpEng` aktif di latar. Jangan bereksperimen optimasi baru tanpa instruksi (pada audit pasca-16C-2 VSync 60 Hz tercatat ~`59,5 FPS` rata-rata / `386` DC; A-B-B-A menyimpulkan tidak ada regresi performa).
- [ ] **Pembersihan PNG Billboard Jalanan Lama (Menunggu Keputusan Pemilik Proyek — BELUM DIHAPUS):**
  - *0 referensi di seluruh repo:* `assets/textures/hd2d/props/prop_fountain.png`, `assets/textures/hd2d/props/prop_streetlamp.png`.
  - *Hanya di cabang fallback lama tidak tercapai (`building_interior.gd` & `_build_townhouse()`):* `assets/textures/hd2d/props/prop_night_tree.png`, `assets/textures/hd2d/props/prop_stall.png`, `assets/textures/hd2d/props/prop_barrels.png` (jika dihapus, bersihkan juga `const`/cabang fallback tersebut).
  - *JANGAN dihapus (dipakai aktif di `stages/shrine_map_3d.gd`):* `prop_dead_tree.png`, `prop_obelisk.png`, `prop_torii.png`, `prop_toro_lantern.png`.
- [ ] **Minor 7(a) & 13B (Opsional):** Interior `cottage_se` sudut lantai/dinding samping (luma tengah kini `52.8`, aman) dan eksterior `armory` agak gelap (`39.1` di 13B, `46.5` di audit akhir).
- [ ] **Aturan Pelaporan Metrik Visual (Tetap Berlaku):** Hindari frasa "identik 100%" bila nilai MAE piksel > 0; selalu laporkan angka MAE dan persentase piksel berubah apa adanya.

## Catatan Audit Tahap 18C — Serangan Dasar Per Senjata (Gavin 6/6 & Grace 6/6 SELESAI)
- [x] **Tahap 18C-1 s.d. 18C-2e (Gavin — 6/6 Senjata, 12 Sheet NB + Tambalan `f7`):** Katana, Pistol, Greatsword, Sabit, Lentera, dan Grimoire selesai dengan pose tubuh unik R & L terpisah di `battle_v2/` (`eed60da`, disetujui).
- [x] **Tahap 18C-3 (Grace — 6/6 Senjata, 12 Sheet NB):** Seluruh 6 senjata dasar Grace (`mc_cewe_pose_basic_*` R & L terpisah, 12/12 PASS `validate_asset_pr.py --mode battle_pose`, kalibrasi `weapon_anchors_female` + `weapon_anchors_female_left`, 6/6 paritas damage Lv.1 identik dengan Gavin, skill Grace tetap terkunci 3/3).
- [ ] **Skill Grace (`[1][2][3]` Katana & senjata lain — Tahap 18B-2 / lanjutan):** Slot skill Grace sengaja tetap terkunci (`3/3`) pada Tahap 18C-3 hingga fase skill Grace dilanjutkan.
- [ ] **Balance `eclipse_slash.tres` & `spirit_lanterns.tres`:** Kedua `.tres` mencantumkan `base_pierce = 99` serta script 2D lama, tetapi `BasicAttack3D` menetapkan `pierce = 1` di Lv.1 (sengaja tidak diubah di 18C-1..18C-3 sesuai aturan `data/weapons/*.tres` 0 baris berubah).



