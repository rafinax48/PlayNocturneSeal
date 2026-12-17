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

## Standar Wajib Bangunan Berikutnya (Tahap 3 dst.)
- **Skala UV atap & material harus benar sejak awal (`32 px/m`)**: Tidak boleh menunggu tahap polesan untuk ukuran genteng/sirap dan batu lantai.
- **Sprite NPC khusus**: Karakter tiap bangunan (mulai dari Mira di `house_sw`) dibuatkan sprite `64×64` sendiri yang konsisten dengan lembar gaya, bukan pinjaman dari sprite generik kota.

