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
- [ ] **(d) 9 prop `cottage_se` dibuat ulang dengan Nano Banana setelah kuota kembali (`assets/buildings/props/sign_bakery_wheat_bread.png`, `prop_bakery_*.png`)**:
  - Ganti 9 prop piksel-art hasil skrip PIL dengan aset hasil Nano Banana agar setara detailnya dengan konsep dan karakter aktif.

## Utang Polesan Tahap 8 — Night Market Hall (`market_hall`)
*(Wajib dikerjakan sebelum rombakan 12 bangunan dinyatakan selesai)*

- [ ] **(a) 10 prop `market_hall` dibuat ulang dengan Nano Banana saat kuota kembali (`assets/buildings/props/sign_market_scale_lantern.png`, `assets/buildings/props/prop_market_*.png`)**:
  - Ganti 10 prop buatan skrip PIL dengan hasil Nano Banana. *(Bagian sprite NPC Pip **DITUTUP** — diganti paket karakter terkunci `assets/sprites/npcs/market_merchant.png`).*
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

## TAHAP GANTI ASET NANO BANANA
*(Daftar terpusat seluruh 130 aset bangunan non-karakter sementara buatan skrip Python PIL yang diganti ulang dengan Nano Banana; 5 sprite NPC lama berstatus DITUTUP karena folder karakter terkunci)*

### Tahap 7 — Toko Roti Malam Ottilie (`cottage_se`)
*(Skrip: `tools/process_otto_and_bakery_props.py`, `tools/generate_bakery_textures.py`)*
- 9 Prop PIL:
  - [ ] `assets/buildings/props/sign_bakery_wheat_bread.png`
  - [ ] `assets/buildings/props/prop_bakery_bread_basket.png`
  - [ ] `assets/buildings/props/prop_bakery_cooling_rack.png`
  - [ ] `assets/buildings/props/prop_bakery_dough_tools.png`
  - [ ] `assets/buildings/props/prop_bakery_firewood_stack.png`
  - [ ] `assets/buildings/props/prop_bakery_flour_sack_open.png`
  - [ ] `assets/buildings/props/prop_bakery_flour_sack_tied.png`
  - [ ] `assets/buildings/props/prop_bakery_peel.png`
  - [ ] `assets/buildings/props/prop_bakery_tray_rolls.png`
- 3 Decal & 4 Tekstur PIL:
  - [ ] `assets/buildings/props/decal_peeling_brick.png`
  - [ ] `assets/buildings/props/decal_flour_footprints.png`
  - [ ] `assets/buildings/props/decal_soot_smudge.png`
  - [ ] `assets/buildings/textures/roof_bakery_brown_shingles.png`
  - [ ] `assets/buildings/textures/plaster_bakery_peeling.png`
  - [ ] `assets/buildings/textures/awning_bakery_stripes.png`
  - [ ] `assets/buildings/textures/door_bakery_arched.png`

### Tahap 8 — Night Market Hall (`market_hall`)
*(Skrip: `tools/process_pip_and_market_props.py`, `tools/generate_market_textures.py`)*
- 1 Sprite NPC PIL (**DITUTUP**):
  - [x] ~~`assets/sprites/npcs/merchant_pip.png`~~ *(DITUTUP — diganti paket karakter terkunci `assets/sprites/npcs/market_merchant.png`)*
- 10 Prop PIL:
  - [ ] `assets/buildings/props/sign_market_scale_lantern.png`
  - [ ] `assets/buildings/props/prop_market_spice_baskets.png`
  - [ ] `assets/buildings/props/prop_market_skewer_cart.png`
  - [ ] `assets/buildings/props/prop_market_fabric_rolls.png`
  - [ ] `assets/buildings/props/prop_market_jewelry_scale.png`
  - [ ] `assets/buildings/props/prop_market_crates_stack.png`
  - [ ] `assets/buildings/props/prop_market_barrels_sack.png`
  - [ ] `assets/buildings/props/prop_market_spice_jars.png`
  - [ ] `assets/buildings/props/prop_market_bunting_cloth.png`
  - [ ] `assets/buildings/props/prop_market_bench.png`
- 4 Tekstur PIL:
  - [ ] `assets/buildings/textures/tent_market_patchwork.png`
  - [ ] `assets/buildings/textures/canopy_market_stripes.png`
  - [ ] `assets/buildings/textures/door_market_double_gate.png`
  - [ ] `assets/buildings/textures/floor_market_cobble_worn.png`

### Tahap 9 — Arsip Kerajaan (`library`, Tahap 9A & 9B)
*(Skrip: `tools/generate_library_textures.py`, `tools/process_aurelia_and_library_props.py`)*
- 1 Sprite NPC PIL (**DITUTUP**):
  - [x] ~~`assets/sprites/npcs/librarian_aurelia.png`~~ *(DITUTUP — diganti paket karakter terkunci `assets/sprites/npcs/librarian_boy.png`)*
- 14 Prop PIL:
  - [ ] `assets/buildings/props/sign_library_open_book.png`
  - [ ] `assets/buildings/props/prop_library_bookshelf_var1.png`
  - [ ] `assets/buildings/props/prop_library_bookshelf_var2.png`
  - [ ] `assets/buildings/props/prop_library_bookshelf_var3.png`
  - [ ] `assets/buildings/props/prop_library_bookshelf_var4.png`
  - [ ] `assets/buildings/props/prop_library_catalog_front.png`
  - [ ] `assets/buildings/props/prop_library_short_shelf.png`
  - [ ] `assets/buildings/props/prop_library_rolling_ladder.png`
  - [ ] `assets/buildings/props/prop_library_green_lamp.png`
  - [ ] `assets/buildings/props/prop_library_globe.png`
  - [ ] `assets/buildings/props/prop_library_scroll_rack.png`
  - [ ] `assets/buildings/props/prop_library_lectern.png`
  - [ ] `assets/buildings/props/prop_library_book_stacks.png`
  - [ ] `assets/buildings/props/prop_library_chair.png`
- 6 Tekstur PIL:
  - [ ] `assets/buildings/textures/stone_library_ivory.png`
  - [ ] `assets/buildings/textures/stone_library_fluted.png`
  - [ ] `assets/buildings/textures/dome_library_patina.png`
  - [ ] `assets/buildings/textures/door_library_mahogany.png`
  - [ ] `assets/buildings/textures/floor_library_stone_dark.png`
  - [ ] `assets/buildings/textures/carpet_library_midnight.png`

### Tahap 10 — Rumah Bangsawan (`noble_manor`, Tahap 10A & 10B)
*(Skrip: `tools/generate_manor_textures.py`, `tools/process_valerian_and_manor_props.py`)*
- 1 Sprite NPC PIL (**DITUTUP**):
  - [x] ~~`assets/sprites/npcs/lord_valerian.png`~~ *(DITUTUP — diganti paket karakter terkunci `assets/sprites/npcs/noble_elder.png`)*
- 14 Prop PIL unik (Tahap 10B, 0% pakai ulang prop `library`):
  - [ ] `assets/buildings/props/sign_manor_valerian_crest.png`
  - [ ] `assets/buildings/props/sign_manor_stone_shield.png`
  - [ ] `assets/buildings/props/prop_manor_exterior_banner.png`
  - [ ] `assets/buildings/props/prop_manor_portrait_lord.png`
  - [ ] `assets/buildings/props/prop_manor_portrait_lady.png`
  - [ ] `assets/buildings/props/prop_manor_portrait_estate.png`
  - [ ] `assets/buildings/props/prop_manor_tapestry_wall.png`
  - [ ] `assets/buildings/props/prop_manor_highback_chair.png`
  - [ ] `assets/buildings/props/prop_manor_table_feast.png`
  - [ ] `assets/buildings/props/prop_manor_chandelier.png`
  - [ ] `assets/buildings/props/prop_manor_sideboard_silver.png`
  - [ ] `assets/buildings/props/prop_manor_study_desk.png`
  - [ ] `assets/buildings/props/prop_manor_leather_armchair.png`
  - [ ] `assets/buildings/props/prop_manor_candelabra_floor.png`
- 6 Tekstur seamless PIL (Tahap 10A & revisi 10B):
  - [ ] `assets/buildings/textures/stone_manor_dark_warm.png`
  - [ ] `assets/buildings/textures/roof_manor_slate_steep.png`
  - [ ] `assets/buildings/textures/wood_manor_ebony_panel.png`
  - [ ] `assets/buildings/textures/door_manor_gothic_ebony.png`
  - [ ] `assets/buildings/textures/floor_manor_stone_dark.png`
  - [ ] `assets/buildings/textures/carpet_manor_burgundy.png`

### Tahap 11 — Bengkel Pandai Besi (`blacksmith`, Tahap 11A & 11B)
*(Skrip: `tools/generate_blacksmith_textures.py`, `tools/process_borin_and_blacksmith_props.py`)*
- 1 Sprite NPC PIL (**DITUTUP**):
  - [x] ~~`assets/sprites/npcs/borin_blacksmith.png`~~ *(DITUTUP — diganti paket karakter terkunci `assets/sprites/npcs/blacksmith.png`)*
- 7 Tekstur PIL (Tahap 11A & 11B):
  - [ ] `assets/buildings/textures/stone_forge_soot.png`
  - [ ] `assets/buildings/textures/brick_forge_scorched.png`
  - [ ] `assets/buildings/textures/roof_forge_soot_dark.png`
  - [ ] `assets/buildings/textures/wood_forge_charred.png`
  - [ ] `assets/buildings/textures/door_forge_dutch_oak.png`
  - [ ] `assets/buildings/textures/floor_forge_flagstone.png`
  - [ ] `assets/buildings/textures/dais_forge_rune_ring.png`
- 16 Prop & Decal unik PIL (Tahap 11B, 0% pakai ulang `library`, `noble_manor`, `armory`):
  - [ ] `assets/buildings/props/sign_forge_anvil.png`
  - [ ] `assets/buildings/props/prop_forge_horseshoes.png`
  - [ ] `assets/buildings/props/prop_forge_ext_tool_rack.png`
  - [ ] `assets/buildings/props/prop_forge_outdoor_anvil.png`
  - [ ] `assets/buildings/props/prop_forge_water_barrel.png`
  - [ ] `assets/buildings/props/prop_forge_coal_heap.png`
  - [ ] `assets/buildings/props/decal_forge_soot_arch.png`
  - [ ] `assets/buildings/props/prop_forge_enhance_anvil.png`
  - [ ] `assets/buildings/props/prop_forge_anvil_work.png`
  - [ ] `assets/buildings/props/prop_forge_slack_tub.png`
  - [ ] `assets/buildings/props/prop_forge_bellows.png`
  - [ ] `assets/buildings/props/prop_forge_grindstone.png`
  - [ ] `assets/buildings/props/prop_forge_tool_rack.png`
  - [ ] `assets/buildings/props/prop_forge_ingot_stacks.png`
  - [ ] `assets/buildings/props/prop_forge_scrap_crate.png`
  - [ ] `assets/buildings/props/prop_forge_charcoal_decal.png`

### Tahap 12 — The Moonlit Tankard (`tavern`, Tahap 12A & 12B)
*(Skrip: `tools/generate_tavern_textures.py`, `tools/process_bram_and_tavern_props.py`)*
- 1 Sprite NPC PIL (**DITUTUP**):
  - [x] ~~`assets/sprites/npcs/innkeeper_bram.png`~~ *(DITUTUP — diganti paket karakter terkunci `assets/sprites/npcs/tavern_cashier.png` + `tavern_server.png`)*
- 7 Tekstur PIL (Tahap 12A & 12B):
  - [ ] `assets/buildings/textures/plaster_tavern_warm_muted.png`
  - [ ] `assets/buildings/textures/stone_tavern_hearth_cobble.png`
  - [ ] `assets/buildings/textures/roof_tavern_cedar_shingle.png`
  - [ ] `assets/buildings/textures/wood_tavern_oak_dark.png`
  - [ ] `assets/buildings/textures/floor_tavern_oak_planks.png`
  - [ ] `assets/buildings/textures/door_tavern_moon_oak.png`
  - [ ] `assets/buildings/textures/rug_tavern_dining.png`
- 24 Prop & Decal unik PIL (Tahap 12B, 0% pakai ulang `library`, `noble_manor`, `armory`, `blacksmith`):
  - [ ] `assets/buildings/props/sign_tavern_moonlit_tankard.png`
  - [ ] `assets/buildings/props/prop_tavern_terrace_bench.png`
  - [ ] `assets/buildings/props/prop_tavern_terrace_kegs.png`
  - [ ] `assets/buildings/props/prop_tavern_terrace_lantern.png`
  - [ ] `assets/buildings/props/prop_tavern_bar_kegs.png`
  - [ ] `assets/buildings/props/prop_tavern_bottle_shelf.png`
  - [ ] `assets/buildings/props/prop_tavern_bar_stool.png`
  - [ ] `assets/buildings/props/prop_tavern_tankard_tray.png`
  - [ ] `assets/buildings/props/prop_tavern_chalkboard.png`
  - [ ] `assets/buildings/props/decal_tavern_ale_spill.png`
  - [ ] `assets/buildings/props/prop_tavern_booth_set.png`
  - [ ] `assets/buildings/props/prop_tavern_candle_cluster.png`
  - [ ] `assets/buildings/props/prop_tavern_wall_sconce.png`
  - [ ] `assets/buildings/props/prop_tavern_bard_lute.png`
  - [ ] `assets/buildings/props/prop_tavern_firewood.png`
  - [ ] `assets/buildings/props/prop_tavern_cauldron.png`
  - [ ] `assets/buildings/props/prop_tavern_moon_banner.png`
  - [ ] `assets/buildings/props/prop_tavern_potted_herb.png`
  - [ ] `assets/buildings/props/prop_tavern_understair_kegs.png`
  - [ ] `assets/buildings/props/prop_tavern_ledger_desk.png`
  - [ ] `assets/buildings/props/prop_tavern_luggage_trunk.png`
  - [ ] `assets/buildings/props/prop_tavern_dining_table_a.png`
  - [ ] `assets/buildings/props/prop_tavern_dining_table_b.png`
  - [ ] `assets/buildings/props/prop_tavern_chandelier.png`

### Aset PIL Tambahan dari Tahap Sebelumnya
- [ ] `assets/buildings/textures/door_apothecary_oak_arched.png` (`tools/build_apothecary_door_tex.py`)
- [ ] `assets/buildings/textures/stone_knight_exterior.png` (`tools/build_house_se_stone_ext.py`)
- [ ] `assets/buildings/props/flame_ember_bed.png`, `assets/buildings/props/flame_organic_outer.png`, `assets/buildings/props/flame_organic_mid.png`, `assets/buildings/props/flame_organic_core.png` (lapisan api prosedural bersama)
- Catatan: tekstur ubin prosedural dari skrip `tools/build_*_textures.py` (Guild Hall, Pondok Botani, Rumah Kerajinan, Armory, Apothecary, Rumah Ksatria) tetap ditinjau bila perlu peningkatan detail bersama saat polesan akhir.

## Standar Wajib Bangunan Berikutnya (Tahap 3 dst.)
- **Skala UV atap & material harus benar sejak awal (`32 px/m`)**: Tidak boleh menunggu tahap polesan untuk ukuran genteng/sirap dan batu lantai.
- **KARAKTER TERKUNCI (`assets/sprites/characters/` & `assets/sprites/npcs/`)**: Seluruh folder karakter pemain dan NPC dikunci berdasarkan folder dan tidak boleh diubah, ditambah, atau dihapus oleh PR aset bangunan (otomatis ditolak `tools/validate_asset_pr.py`).
- **Anti-slop wajib sejak konsep**: Sertakan tanda pemakaian (soot/wear/moss/clutter) dan sedikit asimetri alami sejak konsep agar bangunan terasa hidup dan tidak simetris/duplikatif kaku.
- **Pintu wajib terstandar & lolos audit visual**: Bangunan `tavern`, `blacksmith`, `market_hall`, `noble_manor`, dan `library` (serta `cottage_se`) **wajib** memakai `BuildingStandards.build_standard_door_assembly` dan lolos cek pintu terbaca dari kamera game sebelum dinyatakan selesai.

## Catatan Utang Pasca-Tahap 13B (Dikerjakan di Tahap 13D / Polesan Akhir)
- [x] Batas 8 `OmniLight3D`/mesh di `gl_compatibility` (tercapai 0 mesh > 8, 0 swap jalan 3×).
- [x] Offset label `y/z` eksplisit 12/12 bangunan, kontras pintu `house_sw` & `armory`, warna pintu `blacksmith` (ek hangat) & `library` (mahoni gelap dingin).
- [ ] Minor 13B: Eksterior `armory` (`z_vs_13a = -1.06`, luma tengah `39.1`) masih sedikit lebih gelap dibanding rata-rata baru (`43.5`) — tinjau saat polesan material Tahap 13D.
- [ ] Optimasi performa dari hasil profiling D.1–D.5 -> dikerjakan pada **Tahap 13C**.

## Catatan Polesan Kode Akhir (Dari Review Tahap 14A — Selesai Dikerjakan)
- [x] **`tavern` eksterior (`sign_tavern_moonlit_tankard`):** `modulate` dinaikkan (`1.24, 1.20, 1.12`) dan ukuran `1.48 -> 1.56 m` di `tavern_exterior.gd` agar keterbacaan setara versi PIL.
- [x] **`tavern` interior (`prop_tavern_bottle_shelf` & `decal_tavern_ale_spill`):** `prop_tavern_bottle_shelf` dilebarkan `1.26x` di relung belakang bar dan opasitas `decal_tavern_ale_spill` diturunkan (`0.62 -> 0.30`, `0.50 -> 0.24`) agar serat papan ek tetap terbaca.
- [x] **`blacksmith` interior (`prop_forge_tool_rack`):** diluruskan menghadap kamera di dinding batu utara (`x = 1.88, y = 1.76, z = -3.86`, `rotation = 0 deg`).
- [x] **Verifikasi langsung nyala api `cottage_se` (oven) & `house_se` (obor/lentera):** diverifikasi langsung di dalam game pada sesi cabang `aset/market-bakery` (dengan tangkapan close-up langsung pada mulut oven & 6 titik api `house_se`).
- [ ] **Standar pelaporan metrik visual:** hindari frasa "identik 100%" apabila nilai MAE piksel > 0; selalu laporkan angka MAE dan persentase piksel berubah apa adanya.
- [x] **`house_se` interior (luma `75.1`, batas `<= 75`):** tint lantai sedikit diredam di `house_se_interior.gd` agar luma interior turun nyaman di bawah 75.
- [x] **`armory` interior (luma `38.6`):** dinaikkan ke rentang ~45–50 lewat tint material & 3 `OmniLight3D` eksisting (0 lampu baru) tanpa menghilangkan suasana benteng batu.
- [x] **`noble_manor` interior (`prop_manor_table_feast`):** ditata ulang menjadi 1 piring jamuan utama di tengah taplak meja makan (bebas lampu gantung), menghilangkan duplikat di bawah lampu gantung dan di meja sudut kecil.

## UTANG TERBUKA — Performa Kota
- [ ] **FPS Kota `52,6 FPS` (audit 03:54 WIB, aplikasi latar aktif):** Tercatat rata-rata 4 titik kota `52,6 FPS` (min `39,3 FPS`, `392` draw calls) pada audit 03:54 WIB saat `brave`, `RobloxPlayerBeta`, dan `MsMpEng` aktif di latar. Jangan bereksperimen optimasi baru untuk sementara (referensi kondisi bersih 06:09 WIB: `60,13 FPS` rata-rata / `59,9` min; pasca-polesan: `58,9 FPS` rata-rata / `55,4` min pada `392` draw calls).


