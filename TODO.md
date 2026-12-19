# TODO — Rombak 12 Bangunan (Nocturne Seal)

## Utang Polesan Tahap 1 — Adventurer's Guild Hall
*(Wajib dikerjakan sebelum rombakan 12 bangunan dinyatakan selesai)*

- [x] **(a) Bentuk api perapian interior (`scenes/buildings/guild_hall/guild_hall_interior.gd`)**:
  - Selesai diganti ke komponen bersama `LayeredOrganicFlame` (`scenes/buildings/_shared/layered_organic_flame.gd`) dengan 3 lapis lidah api piksel organik bernapas dan alas bara api berpendar.
- [ ] **(b) Skala sisik genteng biru slate eksterior (`scenes/buildings/guild_hall/guild_hall_exterior.gd` / `assets/buildings/textures/roof_slate_blue.png`)**:
  - Sisik genteng pada atap Guild Hall saat ini masih terlihat terlalu besar.
  - Perlu diperhalus/diperkecil skalanya agar sisik genteng lebih rapat, detail, dan sesuai skala `32 px/m`.

## Utang Polesan Tahap 2 — Pondok Botani Nona (`cottage_sw`)
*(Wajib dikerjakan sebelum rombakan 12 bangunan dinyatakan selesai)*

- [ ] **(a) Skala UV sirap Pondok Botani (`scenes/buildings/pondok_botani/pondok_botani_exterior.gd`)**:
  - Skala sisik sirap pada atap pondok masih perlu dirapikan agar lebih halus dan rapat di `32 px/m`.
- [ ] **(b) Ukuran batu lantai rumah kaca (`scenes/buildings/pondok_botani/pondok_botani_interior.gd`)**:
  - Pola batu lantai pada sayap rumah kaca masih terlihat terlalu besar dibanding skala karakter dan perabot.
- [ ] **(c) Cahaya rumah kaca dari luar (`scenes/buildings/pondok_botani/pondok_botani_exterior.gd`)**:
  - Pendar cahaya hangat dari dalam rumah kaca belum cukup terasa menembus kaca saat dilihat dari luar malam hari.
- [ ] **(d) Posisi label pintu (`scenes/buildings/pondok_botani/pondok_botani_exterior.gd` / `pondok_botani_interior.gd`)**:
  - Posisi `Label3D` pintu keluar/masuk perlu disejajarkan lebih presisi tepat di area pintu tanpa bertabrakan dengan elemen sekitar.

## Utang Polesan Tahap 3 — Rumah Kerajinan Mira (`house_sw`)
*(Wajib dikerjakan sebelum rombakan 12 bangunan dinyatakan selesai)*

- [ ] **(a) Genteng eksterior terlalu gelap di malam hari (`scenes/buildings/house_sw/house_sw_exterior.gd` / `assets/buildings/textures/roof_clay_terracotta.png`)**:
  - Genteng terakota pada atap Rumah Kerajinan tampak terlalu gelap di pencahayaan malam kota; perlu dinaikkan keterbacaan/kontras sisiknya tanpa membuat silau.

## Utang Polesan Tahap 4 — Royal Armory (`armory`)
*(Wajib dikerjakan sebelum rombakan 12 bangunan dinyatakan selesai)*

- [ ] **(a) Label pintu armory menutupi lambang (`scenes/buildings/armory/armory_exterior.gd` / `entities/npcs/kingdom_npc_3d.gd`)**:
  - Saat pemain berada di dekat pintu luar, `Label3D` (`[E] Masuk · Royal Armory`) menumpuk di atas lambang perisai; perlu penyesuaian ketinggian/offset label atau lambang.
- [ ] **(b) Dinding luar dan lantai dalam terlalu biru (`assets/buildings/textures/stone_armory_ashlar.png` / `floor_armory_flagstone.png` / tint material)**:
  - Tone batu dinding luar dan lantai batu dalam condong terlalu kebiruan; perlu dinetralkan ke abu-abu batu tua hangus hangat/gelap agar selaras dengan palet kota.
- [ ] **(c) Lantai kayu terlalu merah-oranye (`scenes/buildings/armory/armory_interior.gd`)**:
  - Dek lantai kayu di sisi kiri dan kanan interior masih tampak terlalu merah-oranye mencolok; perlu digelapkan dan diredam saturasinya.
- [ ] **(d) Karpet kebesaran (`scenes/buildings/armory/armory_interior.gd`)**:
  - Hamparan karpet merah jalur masuk tengah terlihat terlalu lebar dan memanjang mendominasi lantai batu.
- [ ] **(e) Gerigi kurang tinggi (`scenes/buildings/armory/armory_exterior.gd`)**:
  - Merlon/gerigi parapet atap datar benteng perlu ditinggikan sedikit agar siluet bentengnya terbaca lebih tegas.
- [ ] **(f) Polesan anti-slop (`scenes/buildings/armory/armory_exterior.gd` & `armory_interior.gd`)**:
  - Tambahkan tanda pemakaian nyata (baret/jelaga/stone chipping), asimetri tata letak agar tidak serba simetris kaku, isi rak senjata yang berbeda-beda antar rak (tidak mengulang `prop_armory_sword_rack` identik), dan gantungan busur pada kait kayu individual.

## Utang Polesan Tahap 5 — Alchemist Apothecary (`apothecary`)
*(Wajib dikerjakan sebelum rombakan 12 bangunan dinyatakan selesai)*

- [ ] **(a) Atap apothecary terlalu terang/jenuh (`scenes/buildings/apothecary/apothecary_exterior.gd` / `assets/buildings/textures/roof_purple_scales.png`)**:
  - Gelapkan dan turunkan saturasi atap kerucut ke warna plum tua yang selaras dengan suasana malam kota.
- [ ] **(b) Label menutupi pintu (`scenes/buildings/apothecary/apothecary_exterior.gd`)**:
  - Sesuaikan posisi `Label3D` pintu agar tidak menimpa daun pintu maupun jendela/atap.
- [ ] **(c) Menara kurang tinggi (`scenes/buildings/apothecary/apothecary_exterior.gd`)**:
  - Tinggikan proporsi menara agar siluet menara alchemist lebih ramping dan menjulang.
- [ ] **(d) Cerobong bengkok dan asap hilang (`scenes/buildings/apothecary/apothecary_exterior.gd`)**:
  - Perjelas siluet cerobong bengkok agar tidak tenggelam di belakang atap serta tambahkan efek kepulan asap tipis.
- [ ] **(e) Dinding batu interior buram/terlalu hijau (`scenes/buildings/apothecary/apothecary_interior.gd` / `assets/buildings/textures/stone_apothecary_tower.png`)**:
  - Pertajam detail batu dinding interior dan netralkan nuansa kehijauannya.
- [ ] **(f) Dua rak samping depan terlihat miring (`scenes/buildings/apothecary/apothecary_interior.gd`)**:
  - Rapikan orientasi dan penempatan dua rak samping depan (barat & timur) agar tidak tampak janggal terhadap kamera.

## Utang Polesan Tahap 6 — Rumah Ksatria Sir Rowan (`house_se`)
*(Wajib dikerjakan sebelum rombakan 12 bangunan dinyatakan selesai)*

- [ ] **(a) Dinding batu interior terlalu besar dan buram (`scenes/buildings/house_se/house_se_interior.gd` / `assets/buildings/textures/stone_knight_warm_gray.png`)**:
  - Skala batu dinding bagian dalam tampak terlalu besar dan agak buram; perlu diperhalus ke kepadatan batu `32 px/m` yang lebih tajam.
- [ ] **(b) Lantai interior terlalu gelap (`scenes/buildings/house_se/house_se_interior.gd` / `assets/buildings/textures/floor_knight_stone.png` / `wood_knight_planks.png`)**:
  - Warna lantai batu dan papan kayu bagian dalam terlalu gelap; perlu dinaikkan keterbacaannya agar tekstur ubin dan bekas latihan terlihat jelas.

## Utang Polesan Audit Pintu 12 Bangunan
*(Wajib dikerjakan sebelum rombakan 12 bangunan dinyatakan selesai)*

- [ ] **(a) Label menutupi pintu `house_se` dan `apothecary` (`scenes/buildings/house_se/house_se_exterior.gd` & `scenes/buildings/apothecary/apothecary_exterior.gd`)**:
  - Sesuaikan posisi/offset `Label3D` agar saat Kuroha berada dekat pintu, teks tidak menimpa daun pintu sama sekali.
- [ ] **(b) Variasikan warna dan bentuk pintu antar bangunan (`scenes/buildings/*`)**:
  - Pastikan warna kayu/besi, bentuk kusen (lengkung, persegi, ganda, tunggal), dan detail panel pintu bervariasi nyata antar bangunan agar tidak terasa seragam.
- [ ] **(c) Pintu `house_se` diperbesar sedikit (`scenes/buildings/house_se/house_se_exterior.gd`)**:
  - Perbesar sedikit lebar dan tinggi daun pintu Rumah Ksatria Sir Rowan agar proporsinya lebih megah dan sebanding dengan fasad dua lantai.

## Utang Polesan Tahap 7 — Toko Roti Malam Otto (`cottage_se`)
*(Wajib dikerjakan sebelum rombakan 12 bangunan dinyatakan selesai)*

- [ ] **(a) Lantai dan dinding samping interior `cottage_se` terlalu gelap (`scenes/buildings/cottage_se/cottage_se_interior.gd`)**:
  - Naikkan keterbacaan lantai papan kayu/batu dan dinding samping gelap agar detail ruangan tetap jelas tanpa menghilangkan suasana hangat malam.
- [ ] **(b) Oven terlalu jenuh dan bersegi (`scenes/buildings/cottage_se/cottage_se_interior.gd`)**:
  - Kurangi kejenuhan merah bata oven serta haluskan segmen kubah oven bata interior agar siluet kubahnya lebih membulat alami.
- [ ] **(c) Pintu eksterior terlalu ramai (`scenes/buildings/cottage_se/cottage_se_exterior.gd`)**:
  - Sederhanakan ornamen di sekitar/atas pintu eksterior (pita, paku, dan susunan batu lengkung) agar pintu lebih rapi dan tidak penuh sesak.
- [ ] **(d) 9 prop `cottage_se` dibuat ulang dengan Nano Banana setelah kuota kembali (`assets/buildings/props/sign_bakery_wheat_bread.png`, `prop_bakery_*.png`)**:
  - Ganti 9 prop piksel-art hasil skrip PIL dengan aset hasil Nano Banana agar setara detailnya dengan sprite Otto dan konsep.

## Standar Wajib Bangunan Berikutnya (Tahap 3 dst.)
- **Skala UV atap & material harus benar sejak awal (`32 px/m`)**: Tidak boleh menunggu tahap polesan untuk ukuran genteng/sirap dan batu lantai.
- **Sprite NPC khusus**: Karakter tiap bangunan (mulai dari Mira di `house_sw`) dibuatkan sprite `64×64` sendiri yang konsisten dengan lembar gaya, bukan pinjaman dari sprite generik kota.
- **Anti-slop wajib sejak konsep**: Sertakan tanda pemakaian (soot/wear/moss/clutter) dan sedikit asimetri alami sejak konsep agar bangunan terasa hidup dan tidak simetris/duplikatif kaku.
- **Pintu wajib terstandar & lolos audit visual**: Bangunan `tavern`, `blacksmith`, `market_hall`, `noble_manor`, dan `library` (serta `cottage_se`) **wajib** memakai `BuildingStandards.build_standard_door_assembly` dan lolos cek pintu terbaca dari kamera game sebelum dinyatakan selesai.

