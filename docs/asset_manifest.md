# Asset Manifest — Aset Bangunan (130/130 Selesai) & Objek Jalanan 3D (Nocturne Seal)

Dokumen ini adalah **sumber kebenaran tunggal (*single source of truth*)** bagi kontributor aset prop/decal/tekstur bangunan, pemroses `tools/process_nano_banana_sheet.py`, dan validator otomatis `tools/validate_asset_pr.py`. Seluruh prompt elemen non-berulang wajib mengikuti **[`docs/nano_banana_batch_plan.md`](nano_banana_batch_plan.md)**.

> **STATUS TERKINI (`feat/rombak-12-bangunan`):**
> - **Aset Bangunan Non-Karakter:** **130/130 SELESAI** & terintegrasi (0 konflik) dari 4 cabang aset.
> - **KARAKTER TERKUNCI:** Seluruh folder `assets/sprites/characters/` dan `assets/sprites/npcs/` **dikunci total berdasarkan folder**. Kelima entri sprite NPC lama tetap dikeluarkan dari manifest dan validator.
> - **Objek Jalanan 3D (Tahap 16A–16C-2):** **SELESAI** & ter-merge (`--no-ff`) menggunakan **Super-Atlas `256×256`** (`assets/textures/hd2d/street_3d/street_props_atlas_256.png`) + `street_foliage_atlas.png` (`128×128`) + 3 shader air mancur (`r = 0.78 m`).
> - **Aturan Tekstur Wajib:** Tekstur berulang (*seamless tiling*) **wajib prosedural seamless lulus uji tegel 3×3**; **Nano Banana HANYA untuk elemen non-berulang** (prop, tanda, panel pintu, rumpun daun, dan panel aksen Super-Atlas).

## Ringkasan 4 Cabang Aset Bangunan (130/130 Selesai, 0 Overlap)

| Cabang Kerja | Status | Cakupan Bangunan / Jenis | Total | P1 | P2 | P3 |
| :--- | :---: | :--- | ---: | ---: | ---: | ---: |
| `aset/blacksmith` | **SELESAI (27/27)** | `blacksmith` (23), `shared (api)` (4) | **27** | 3 | 19 | 5 |
| `aset/tavern` | **SELESAI (31/31)** | `tavern` (31: 24 prop/decal + 7 tekstur) | **31** | 5 | 25 | 1 |
| `aset/market-bakery` | **SELESAI (32/32)** | `cottage_se` (16), `market_hall` (14), `apothecary` (1), `house_se` (1) | **32** | 7 | 22 | 3 |
| `aset/library-manor` | **SELESAI (40/40)** | `library` (20), `noble_manor` (20) | **40** | 11 | 29 | 0 |
| **Total Bangunan** | **130/130 SELESAI** | **Seluruh Aset Bangunan Non-Karakter** | **130** | **26** | **95** | **9** |

### Legenda Prioritas
- **P1 (Tinggi):** Papan nama (`sign_*`), pintu (`door_*`), atap tenda pasar, dan prop fokus hero bangunan.
- **P2 (Sedang):** Perabot, prop utama interior/eksterior, dan tekstur seamless `32 px/m`.
- **P3 (Rendah):** Decal lantai/dinding (`decal_*`) dan 4 lapisan api prosedural bersama (`flame_*`).

---

## Tabel Lengkap 130 Aset PIL Non-Karakter

| No | Berkas | Ukuran | Bangunan | Kategori | Prioritas | Cabang Disarankan |
| ---: | :--- | :---: | :--- | :--- | :---: | :--- |
| 1 | `assets/buildings/props/prop_forge_enhance_anvil.png` | `96x80` | `blacksmith` | Prop | **P1** | `aset/blacksmith` |
| 2 | `assets/buildings/props/sign_forge_anvil.png` | `64x64` | `blacksmith` | Prop | **P1** | `aset/blacksmith` |
| 3 | `assets/buildings/textures/door_forge_dutch_oak.png` | `64x64` | `blacksmith` | Tekstur | **P1** | `aset/blacksmith` |
| 4 | `assets/buildings/props/prop_forge_anvil_work.png` | `64x64` | `blacksmith` | Prop | **P2** | `aset/blacksmith` |
| 5 | `assets/buildings/props/prop_forge_bellows.png` | `80x64` | `blacksmith` | Prop | **P2** | `aset/blacksmith` |
| 6 | `assets/buildings/props/prop_forge_charcoal_decal.png` | `64x64` | `blacksmith` | Prop | **P2** | `aset/blacksmith` |
| 7 | `assets/buildings/props/prop_forge_coal_heap.png` | `64x48` | `blacksmith` | Prop | **P2** | `aset/blacksmith` |
| 8 | `assets/buildings/props/prop_forge_ext_tool_rack.png` | `64x64` | `blacksmith` | Prop | **P2** | `aset/blacksmith` |
| 9 | `assets/buildings/props/prop_forge_grindstone.png` | `64x64` | `blacksmith` | Prop | **P2** | `aset/blacksmith` |
| 10 | `assets/buildings/props/prop_forge_horseshoes.png` | `64x48` | `blacksmith` | Prop | **P2** | `aset/blacksmith` |
| 11 | `assets/buildings/props/prop_forge_ingot_stacks.png` | `64x64` | `blacksmith` | Prop | **P2** | `aset/blacksmith` |
| 12 | `assets/buildings/props/prop_forge_outdoor_anvil.png` | `64x64` | `blacksmith` | Prop | **P2** | `aset/blacksmith` |
| 13 | `assets/buildings/props/prop_forge_scrap_crate.png` | `64x64` | `blacksmith` | Prop | **P2** | `aset/blacksmith` |
| 14 | `assets/buildings/props/prop_forge_slack_tub.png` | `64x64` | `blacksmith` | Prop | **P2** | `aset/blacksmith` |
| 15 | `assets/buildings/props/prop_forge_tool_rack.png` | `96x64` | `blacksmith` | Prop | **P2** | `aset/blacksmith` |
| 16 | `assets/buildings/props/prop_forge_water_barrel.png` | `64x64` | `blacksmith` | Prop | **P2** | `aset/blacksmith` |
| 17 | `assets/buildings/textures/brick_forge_scorched.png` | `64x64` | `blacksmith` | Tekstur | **P2** | `aset/blacksmith` |
| 18 | `assets/buildings/textures/dais_forge_rune_ring.png` | `64x64` | `blacksmith` | Tekstur | **P2** | `aset/blacksmith` |
| 19 | `assets/buildings/textures/floor_forge_flagstone.png` | `64x64` | `blacksmith` | Tekstur | **P2** | `aset/blacksmith` |
| 20 | `assets/buildings/textures/roof_forge_soot_dark.png` | `64x64` | `blacksmith` | Tekstur | **P2** | `aset/blacksmith` |
| 21 | `assets/buildings/textures/stone_forge_soot.png` | `64x64` | `blacksmith` | Tekstur | **P2** | `aset/blacksmith` |
| 22 | `assets/buildings/textures/wood_forge_charred.png` | `64x64` | `blacksmith` | Tekstur | **P2** | `aset/blacksmith` |
| 23 | `assets/buildings/props/decal_forge_soot_arch.png` | `64x48` | `blacksmith` | Decal | **P3** | `aset/blacksmith` |
| 24 | `assets/buildings/props/flame_ember_bed.png` | `64x32` | `shared (api)` | Prop (Api) | **P3** | `aset/blacksmith` |
| 25 | `assets/buildings/props/flame_organic_core.png` | `128x32` | `shared (api)` | Prop (Api) | **P3** | `aset/blacksmith` |
| 26 | `assets/buildings/props/flame_organic_mid.png` | `128x32` | `shared (api)` | Prop (Api) | **P3** | `aset/blacksmith` |
| 27 | `assets/buildings/props/flame_organic_outer.png` | `128x32` | `shared (api)` | Prop (Api) | **P3** | `aset/blacksmith` |
| 28 | `assets/buildings/props/prop_tavern_chandelier.png` | `96x64` | `tavern` | Prop | **P1** | `aset/tavern` |
| 29 | `assets/buildings/props/prop_tavern_dining_table_a.png` | `112x76` | `tavern` | Prop | **P1** | `aset/tavern` |
| 30 | `assets/buildings/props/prop_tavern_dining_table_b.png` | `112x76` | `tavern` | Prop | **P1** | `aset/tavern` |
| 31 | `assets/buildings/props/sign_tavern_moonlit_tankard.png` | `80x80` | `tavern` | Prop | **P1** | `aset/tavern` |
| 32 | `assets/buildings/textures/door_tavern_moon_oak.png` | `64x64` | `tavern` | Tekstur | **P1** | `aset/tavern` |
| 33 | `assets/buildings/props/prop_tavern_bar_kegs.png` | `96x64` | `tavern` | Prop | **P2** | `aset/tavern` |
| 34 | `assets/buildings/props/prop_tavern_bar_stool.png` | `48x56` | `tavern` | Prop | **P2** | `aset/tavern` |
| 35 | `assets/buildings/props/prop_tavern_bard_lute.png` | `64x64` | `tavern` | Prop | **P2** | `aset/tavern` |
| 36 | `assets/buildings/props/prop_tavern_booth_set.png` | `96x72` | `tavern` | Prop | **P2** | `aset/tavern` |
| 37 | `assets/buildings/props/prop_tavern_bottle_shelf.png` | `96x64` | `tavern` | Prop | **P2** | `aset/tavern` |
| 38 | `assets/buildings/props/prop_tavern_candle_cluster.png` | `48x48` | `tavern` | Prop | **P2** | `aset/tavern` |
| 39 | `assets/buildings/props/prop_tavern_cauldron.png` | `64x64` | `tavern` | Prop | **P2** | `aset/tavern` |
| 40 | `assets/buildings/props/prop_tavern_chalkboard.png` | `64x64` | `tavern` | Prop | **P2** | `aset/tavern` |
| 41 | `assets/buildings/props/prop_tavern_firewood.png` | `64x56` | `tavern` | Prop | **P2** | `aset/tavern` |
| 42 | `assets/buildings/props/prop_tavern_ledger_desk.png` | `64x64` | `tavern` | Prop | **P2** | `aset/tavern` |
| 43 | `assets/buildings/props/prop_tavern_luggage_trunk.png` | `64x56` | `tavern` | Prop | **P2** | `aset/tavern` |
| 44 | `assets/buildings/props/prop_tavern_moon_banner.png` | `64x80` | `tavern` | Prop | **P2** | `aset/tavern` |
| 45 | `assets/buildings/props/prop_tavern_potted_herb.png` | `48x56` | `tavern` | Prop | **P2** | `aset/tavern` |
| 46 | `assets/buildings/props/prop_tavern_tankard_tray.png` | `64x48` | `tavern` | Prop | **P2** | `aset/tavern` |
| 47 | `assets/buildings/props/prop_tavern_terrace_bench.png` | `80x56` | `tavern` | Prop | **P2** | `aset/tavern` |
| 48 | `assets/buildings/props/prop_tavern_terrace_kegs.png` | `64x64` | `tavern` | Prop | **P2** | `aset/tavern` |
| 49 | `assets/buildings/props/prop_tavern_terrace_lantern.png` | `48x64` | `tavern` | Prop | **P2** | `aset/tavern` |
| 50 | `assets/buildings/props/prop_tavern_understair_kegs.png` | `80x64` | `tavern` | Prop | **P2** | `aset/tavern` |
| 51 | `assets/buildings/props/prop_tavern_wall_sconce.png` | `48x56` | `tavern` | Prop | **P2** | `aset/tavern` |
| 52 | `assets/buildings/textures/floor_tavern_oak_planks.png` | `64x64` | `tavern` | Tekstur | **P2** | `aset/tavern` |
| 53 | `assets/buildings/textures/plaster_tavern_warm_muted.png` | `64x64` | `tavern` | Tekstur | **P2** | `aset/tavern` |
| 54 | `assets/buildings/textures/roof_tavern_cedar_shingle.png` | `64x64` | `tavern` | Tekstur | **P2** | `aset/tavern` |
| 55 | `assets/buildings/textures/rug_tavern_dining.png` | `64x64` | `tavern` | Tekstur | **P2** | `aset/tavern` |
| 56 | `assets/buildings/textures/stone_tavern_hearth_cobble.png` | `64x64` | `tavern` | Tekstur | **P2** | `aset/tavern` |
| 57 | `assets/buildings/textures/wood_tavern_oak_dark.png` | `64x64` | `tavern` | Tekstur | **P2** | `aset/tavern` |
| 58 | `assets/buildings/props/decal_tavern_ale_spill.png` | `64x64` | `tavern` | Decal | **P3** | `aset/tavern` |
| 59 | `assets/buildings/textures/door_apothecary_oak_arched.png` | `64x64` | `apothecary` | Tekstur | **P1** | `aset/market-bakery` |
| 60 | `assets/buildings/props/sign_bakery_wheat_bread.png` | `64x48` | `cottage_se` | Prop | **P1** | `aset/market-bakery` |
| 61 | `assets/buildings/textures/door_bakery_arched.png` | `64x64` | `cottage_se` | Tekstur | **P1** | `aset/market-bakery` |
| 62 | `assets/buildings/props/prop_market_skewer_cart.png` | `80x80` | `market_hall` | Prop | **P1** | `aset/market-bakery` |
| 63 | `assets/buildings/props/sign_market_scale_lantern.png` | `64x48` | `market_hall` | Prop | **P1** | `aset/market-bakery` |
| 64 | `assets/buildings/textures/door_market_double_gate.png` | `64x64` | `market_hall` | Tekstur | **P1** | `aset/market-bakery` |
| 65 | `assets/buildings/textures/tent_market_patchwork.png` | `64x64` | `market_hall` | Tekstur | **P1** | `aset/market-bakery` |
| 66 | `assets/buildings/props/prop_bakery_bread_basket.png` | `56x56` | `cottage_se` | Prop | **P2** | `aset/market-bakery` |
| 67 | `assets/buildings/props/prop_bakery_cooling_rack.png` | `64x80` | `cottage_se` | Prop | **P2** | `aset/market-bakery` |
| 68 | `assets/buildings/props/prop_bakery_dough_tools.png` | `80x48` | `cottage_se` | Prop | **P2** | `aset/market-bakery` |
| 69 | `assets/buildings/props/prop_bakery_firewood_stack.png` | `64x48` | `cottage_se` | Prop | **P2** | `aset/market-bakery` |
| 70 | `assets/buildings/props/prop_bakery_flour_sack_open.png` | `64x56` | `cottage_se` | Prop | **P2** | `aset/market-bakery` |
| 71 | `assets/buildings/props/prop_bakery_flour_sack_tied.png` | `48x56` | `cottage_se` | Prop | **P2** | `aset/market-bakery` |
| 72 | `assets/buildings/props/prop_bakery_peel.png` | `32x80` | `cottage_se` | Prop | **P2** | `aset/market-bakery` |
| 73 | `assets/buildings/props/prop_bakery_tray_rolls.png` | `64x48` | `cottage_se` | Prop | **P2** | `aset/market-bakery` |
| 74 | `assets/buildings/textures/awning_bakery_stripes.png` | `64x64` | `cottage_se` | Tekstur | **P2** | `aset/market-bakery` |
| 75 | `assets/buildings/textures/plaster_bakery_peeling.png` | `64x64` | `cottage_se` | Tekstur | **P2** | `aset/market-bakery` |
| 76 | `assets/buildings/textures/roof_bakery_brown_shingles.png` | `64x64` | `cottage_se` | Tekstur | **P2** | `aset/market-bakery` |
| 77 | `assets/buildings/textures/stone_knight_exterior.png` | `64x64` | `house_se` | Tekstur | **P2** | `aset/market-bakery` |
| 78 | `assets/buildings/props/prop_market_barrels_sack.png` | `64x56` | `market_hall` | Prop | **P2** | `aset/market-bakery` |
| 79 | `assets/buildings/props/prop_market_bench.png` | `64x40` | `market_hall` | Prop | **P2** | `aset/market-bakery` |
| 80 | `assets/buildings/props/prop_market_bunting_cloth.png` | `80x32` | `market_hall` | Prop | **P2** | `aset/market-bakery` |
| 81 | `assets/buildings/props/prop_market_crates_stack.png` | `64x64` | `market_hall` | Prop | **P2** | `aset/market-bakery` |
| 82 | `assets/buildings/props/prop_market_fabric_rolls.png` | `64x64` | `market_hall` | Prop | **P2** | `aset/market-bakery` |
| 83 | `assets/buildings/props/prop_market_jewelry_scale.png` | `64x56` | `market_hall` | Prop | **P2** | `aset/market-bakery` |
| 84 | `assets/buildings/props/prop_market_spice_baskets.png` | `80x56` | `market_hall` | Prop | **P2** | `aset/market-bakery` |
| 85 | `assets/buildings/props/prop_market_spice_jars.png` | `64x48` | `market_hall` | Prop | **P2** | `aset/market-bakery` |
| 86 | `assets/buildings/textures/canopy_market_stripes.png` | `64x64` | `market_hall` | Tekstur | **P2** | `aset/market-bakery` |
| 87 | `assets/buildings/textures/floor_market_cobble_worn.png` | `64x64` | `market_hall` | Tekstur | **P2** | `aset/market-bakery` |
| 88 | `assets/buildings/props/decal_flour_footprints.png` | `64x128` | `cottage_se` | Decal | **P3** | `aset/market-bakery` |
| 89 | `assets/buildings/props/decal_peeling_brick.png` | `64x64` | `cottage_se` | Decal | **P3** | `aset/market-bakery` |
| 90 | `assets/buildings/props/decal_soot_smudge.png` | `64x64` | `cottage_se` | Decal | **P3** | `aset/market-bakery` |
| 91 | `assets/buildings/props/prop_library_globe.png` | `64x64` | `library` | Prop | **P1** | `aset/library-manor` |
| 92 | `assets/buildings/props/sign_library_open_book.png` | `64x64` | `library` | Prop | **P1** | `aset/library-manor` |
| 93 | `assets/buildings/textures/door_library_mahogany.png` | `64x64` | `library` | Tekstur | **P1** | `aset/library-manor` |
| 94 | `assets/buildings/props/prop_manor_chandelier.png` | `64x64` | `noble_manor` | Prop | **P1** | `aset/library-manor` |
| 95 | `assets/buildings/props/prop_manor_portrait_estate.png` | `64x64` | `noble_manor` | Prop | **P1** | `aset/library-manor` |
| 96 | `assets/buildings/props/prop_manor_portrait_lady.png` | `64x64` | `noble_manor` | Prop | **P1** | `aset/library-manor` |
| 97 | `assets/buildings/props/prop_manor_portrait_lord.png` | `64x64` | `noble_manor` | Prop | **P1** | `aset/library-manor` |
| 98 | `assets/buildings/props/prop_manor_sideboard_silver.png` | `64x64` | `noble_manor` | Prop | **P1** | `aset/library-manor` |
| 99 | `assets/buildings/props/sign_manor_stone_shield.png` | `64x64` | `noble_manor` | Prop | **P1** | `aset/library-manor` |
| 100 | `assets/buildings/props/sign_manor_valerian_crest.png` | `64x64` | `noble_manor` | Prop | **P1** | `aset/library-manor` |
| 101 | `assets/buildings/textures/door_manor_gothic_ebony.png` | `64x64` | `noble_manor` | Tekstur | **P1** | `aset/library-manor` |
| 102 | `assets/buildings/props/prop_library_book_stacks.png` | `64x64` | `library` | Prop | **P2** | `aset/library-manor` |
| 103 | `assets/buildings/props/prop_library_bookshelf_var1.png` | `64x64` | `library` | Prop | **P2** | `aset/library-manor` |
| 104 | `assets/buildings/props/prop_library_bookshelf_var2.png` | `64x64` | `library` | Prop | **P2** | `aset/library-manor` |
| 105 | `assets/buildings/props/prop_library_bookshelf_var3.png` | `64x64` | `library` | Prop | **P2** | `aset/library-manor` |
| 106 | `assets/buildings/props/prop_library_bookshelf_var4.png` | `64x64` | `library` | Prop | **P2** | `aset/library-manor` |
| 107 | `assets/buildings/props/prop_library_catalog_front.png` | `64x64` | `library` | Prop | **P2** | `aset/library-manor` |
| 108 | `assets/buildings/props/prop_library_chair.png` | `64x64` | `library` | Prop | **P2** | `aset/library-manor` |
| 109 | `assets/buildings/props/prop_library_green_lamp.png` | `64x64` | `library` | Prop | **P2** | `aset/library-manor` |
| 110 | `assets/buildings/props/prop_library_lectern.png` | `64x64` | `library` | Prop | **P2** | `aset/library-manor` |
| 111 | `assets/buildings/props/prop_library_rolling_ladder.png` | `64x64` | `library` | Prop | **P2** | `aset/library-manor` |
| 112 | `assets/buildings/props/prop_library_scroll_rack.png` | `64x64` | `library` | Prop | **P2** | `aset/library-manor` |
| 113 | `assets/buildings/props/prop_library_short_shelf.png` | `64x64` | `library` | Prop | **P2** | `aset/library-manor` |
| 114 | `assets/buildings/textures/carpet_library_midnight.png` | `64x64` | `library` | Tekstur | **P2** | `aset/library-manor` |
| 115 | `assets/buildings/textures/dome_library_patina.png` | `64x64` | `library` | Tekstur | **P2** | `aset/library-manor` |
| 116 | `assets/buildings/textures/floor_library_stone_dark.png` | `64x64` | `library` | Tekstur | **P2** | `aset/library-manor` |
| 117 | `assets/buildings/textures/stone_library_fluted.png` | `64x64` | `library` | Tekstur | **P2** | `aset/library-manor` |
| 118 | `assets/buildings/textures/stone_library_ivory.png` | `64x64` | `library` | Tekstur | **P2** | `aset/library-manor` |
| 119 | `assets/buildings/props/prop_manor_candelabra_floor.png` | `64x64` | `noble_manor` | Prop | **P2** | `aset/library-manor` |
| 120 | `assets/buildings/props/prop_manor_exterior_banner.png` | `64x64` | `noble_manor` | Prop | **P2** | `aset/library-manor` |
| 121 | `assets/buildings/props/prop_manor_highback_chair.png` | `64x64` | `noble_manor` | Prop | **P2** | `aset/library-manor` |
| 122 | `assets/buildings/props/prop_manor_leather_armchair.png` | `64x64` | `noble_manor` | Prop | **P2** | `aset/library-manor` |
| 123 | `assets/buildings/props/prop_manor_study_desk.png` | `64x64` | `noble_manor` | Prop | **P2** | `aset/library-manor` |
| 124 | `assets/buildings/props/prop_manor_table_feast.png` | `64x64` | `noble_manor` | Prop | **P2** | `aset/library-manor` |
| 125 | `assets/buildings/props/prop_manor_tapestry_wall.png` | `64x64` | `noble_manor` | Prop | **P2** | `aset/library-manor` |
| 126 | `assets/buildings/textures/carpet_manor_burgundy.png` | `64x64` | `noble_manor` | Tekstur | **P2** | `aset/library-manor` |
| 127 | `assets/buildings/textures/floor_manor_stone_dark.png` | `64x64` | `noble_manor` | Tekstur | **P2** | `aset/library-manor` |
| 128 | `assets/buildings/textures/roof_manor_slate_steep.png` | `64x64` | `noble_manor` | Tekstur | **P2** | `aset/library-manor` |
| 129 | `assets/buildings/textures/stone_manor_dark_warm.png` | `64x64` | `noble_manor` | Tekstur | **P2** | `aset/library-manor` |
| 130 | `assets/buildings/textures/wood_manor_ebony_panel.png` | `64x64` | `noble_manor` | Tekstur | **P2** | `aset/library-manor` |

---

## Aset Objek Jalanan 3D & Super-Atlas (`assets/textures/hd2d/street_3d/`, Tahap 16A–16C-2 — SELESAI)

Seluruh objek jalanan kota (lampu jalan, bangku, pohon malam Opsi 1, Air Mancur Bulan mengalir `r = 0.78 m`, meja & kursi plaza, lapak pasar, tong & peti tematik, gerobak dagang beroda jari-jari, serta pagar/langkan teras) menggunakan aset berikut (total **3 panggilan Nano Banana** kumulatif untuk seluruh Tahap 16B–16C; **0 panggilan** untuk ubin berulang):

| Berkas | Ukuran | Jenis & Sumber | Peran di Game (`Nearest`, `32 px/m`) | Status |
| :--- | :---: | :--- | :--- | :---: |
| `assets/textures/hd2d/street_3d/street_props_atlas_256.png` | `256x256` | Super-Atlas 4×4 slot `64×64` (8 ubin prosedural 3×3 QA + 4 panel Nano Banana non-berulang) | Satu material tunggal untuk seluruh sel kavling `StreetPropLotCells` (`opaque` & `micro`) | **SELESAI** |
| `assets/textures/hd2d/street_3d/street_foliage_atlas.png` | `128x128` | Atlas 2×2 rumpun daun Nano Banana (terkunci Opsi 1 `-15%`) | Pohon malam 3D multi-lapis (11–12 kartu/pohon, bayangan inti saja) | **SELESAI** |
| `assets/textures/hd2d/street_3d/street_iron_wrought.png` | `64x64` | Ubin prosedural seamless (lulus uji tegel 3×3) | Sumber slot 0 (`SLOT_IRON`) & slot 11 (`SLOT_IRON_DARK`) | **SELESAI** |
| `assets/textures/hd2d/street_3d/street_brass_aged.png` | `64x64` | Ubin prosedural seamless (lulus uji tegel 3×3) | Sumber slot 1 (`SLOT_BRASS`) | **SELESAI** |
| `assets/textures/hd2d/street_3d/street_oak_planks.png` | `64x64` | Ubin prosedural seamless (lulus uji tegel 3×3) | Sumber slot 2 (`SLOT_OAK`) & slot 10 (`SLOT_DARK_OAK`) | **SELESAI** |
| `assets/textures/hd2d/street_3d/street_stone_plinth.png` | `64x64` | Ubin prosedural seamless (lulus uji tegel 3×3) | Sumber slot 3 (`SLOT_STONE`) & slot 5 (`SLOT_WET_STONE`) | **SELESAI** |
| `assets/textures/hd2d/street_3d/street_tree_bark.png` | `64x64` | Ubin prosedural seamless (lulus uji tegel 3×3) | Batang & cabang pohon malam 3D (`luma ~29.3`) | **SELESAI** |
| `assets/textures/hd2d/street_3d/street_foliage_a.png` | `64x64` | Elemen non-berulang Nano Banana (alpha, 0 magenta) | Sumber rumpun daun A untuk `street_foliage_atlas.png` | **SELESAI** |
| `assets/textures/hd2d/street_3d/street_foliage_b.png` | `64x64` | Elemen non-berulang Nano Banana (alpha, 0 magenta) | Sumber rumpun daun B untuk `street_foliage_atlas.png` | **SELESAI** |
| `assets/textures/hd2d/street_3d/street_foliage_crown.png` | `64x64` | Elemen non-berulang Nano Banana (alpha, 0 magenta) | Sumber rumpun mahkota untuk `street_foliage_atlas.png` | **SELESAI** |
| `assets/shaders/fountain_water_pool.gdshader` | Shader | Shader riak kolam terkuantisasi | Permukaan kolam bawah & mangkuk atas (`r = 0.78 m`), `+1 DC` | **SELESAI** |
| `assets/shaders/fountain_water_curtain.gdshader` | Shader | Shader tirai air scroll vertikal piksel | 4 pancuran atas + 8 tirai air bawah, `+1 DC` | **SELESAI** |
| `assets/shaders/fountain_droplets_mm.gdshader` | Shader | Vertex-shader `MultiMeshInstance3D` (38 instans) | Tetesan, percikan & kabut dasar air mancur, `+1 DC` | **SELESAI** |

---

## Tahap 17 — Lingkungan Kota, Kanal Sungai, Portal 3D, Tembok Batas & Suasana Angin (`feat/suasana-batas-kota`)

| Berkas | Jenis / Ukuran | Sumber & Aturan | Keterangan | Status |
| :--- | :---: | :--- | :--- | :---: |
| `assets/textures/hd2d/town_env/paving_*.png` (4 berkas) | `64x64` | Prosedural seamless 3×3 QA (abu-cokelat hangat) | Cobble plaza, flagstone gang, promenade, curb & selokan (`32 px/m`) | **SELESAI** |
| `assets/textures/hd2d/town_env/wall_fortress_ashlar.png` | `64x64` | Prosedural seamless 3×3 QA | Tembok benteng 4 sisi, menara sudut, Gerbang Selatan, kanal & portal | **SELESAI** |
| `assets/textures/hd2d/town_env/terrain_outer_skirt.png` | `64x64` | Prosedural seamless 3×3 QA | Rok lahan luar Barat/Timur/Selatan penutup void | **SELESAI** |
| `assets/textures/hd2d/town_env/town_ground_decals_atlas.png` | `128x128` | Atlas 2×2 (Nano Banana retak/lumut/genangan + jejak roda samar) | 38 decal non-berulang per sel kavling (`shadow OFF`) | **SELESAI** |
| `assets/textures/hd2d/town_env/moon_pixel_harvest.png` | `64x64` | Prosedural piksel | Bulan purnama piksel di latar utara (`DistantCitadelBackdrop`) | **SELESAI** |
| `assets/shaders/night_sky_stars.gdshader` | Shader `sky` | Statis **TANPA `TIME`** (dibake 1× saat load, `0.00 ms` runtime) | Langit malam berbintang (bebas rebake radiance cubemap!) | **SELESAI** |
| `assets/shaders/shrine_portal_vortex.gdshader` | Shader `spatial` | Pusaran piksel terkuantisasi `56×68` (5 warna malam) | Portal 3D Gotik-Rune (`DungeonGate`, hemat `-7 DC`, `0` lampu baru) | **SELESAI** |
| `assets/shaders/portal_ground_rune.gdshader` | Shader `spatial` | Lingkaran rune piksel `64×64` berputar berlawanan arah | Alas rune lantai Portal 3D | **SELESAI** |
| `assets/shaders/portal_sparks_mm.gdshader` | Shader `spatial` | `MultiMeshInstance3D` (28 percikan naik, `shadow OFF`) | Percikan energi portal & bara 2 anglo batu | **SELESAI** |
| `assets/shaders/town_canal_water.gdshader` | Shader `spatial` | Air piksel terkuantisasi scroll Barat→Timur + busa tepi & sluice | Kanal sungai pengganti `RetainingWall` (`x=-29.2..+29.2`, `0` OmniLight) | **SELESAI** |
| `assets/shaders/npc_guard_rim.gdshader` | Shader `spatial` | Lantai ambient + rim 1 px pada `AnimatedSprite3D` | Keterbacaan 4 penjaga inti (G1–G4); `royal_guard.png` tetap **TERKUNCI** | **SELESAI** |
| `assets/shaders/wind_dust_mm.gdshader` | Shader `spatial` | `MultiMeshInstance3D` (92 kuad, vertex shader, custom AABB, `shadow OFF`) | Debu & serbuk angin halus arah konsisten Barat→Timur (`+1 DC`) | **SELESAI** |
| `assets/shaders/wind_leaves_mm.gdshader` | Shader `spatial` | `MultiMeshInstance3D` (46 kuad daun piksel teal/emas, custom AABB) | Daun gugur berorbit sinus & melayang Barat→Timur (`+1 DC`) | **SELESAI** |
| `assets/shaders/foliage_wind_sway.gdshader` | Shader `spatial` | Vertex sway pada `foliage_atlas` (tetap kunci Opsi 1 `0.83/0.83/0.81`) | Ayunan halus tajuk pohon mengikuti angin Barat→Timur (`+0 DC`) | **SELESAI** |
| `assets/shaders/cloth_banner_sway.gdshader` | Shader `spatial` | Vertex sway berpaku di tepi atas (`UV.y=0`), `cull_disabled`, `shadow OFF` | Ayunan kain `NorthRampart_Banners`, `SouthGate_Banners`, Armory, Guild Hall & awning Bakery (`+0 DC`) | **SELESAI** |

---

## Tahap 18B–18C — Pose Battle MC (`assets/sprites/characters/battle_v2/`, Cabang `feat/battle-gerakan-mc`)

> **Aturan Whitelist `battle_v2/`:** Seluruh sprite MC lama (`mc_cowo_*` & `mc_cewe_*` di root `assets/sprites/characters/`) serta seluruh `assets/sprites/npcs/` tetap **TERKUNCI (0 berkas diubah)**. Semua pose battle baru berupa **FILE BARU** di `assets/sprites/characters/battle_v2/`, diproses via `tools/install_battle_pose.py` (`--scale-ref upright`, target `57 px`, `foot_y=61`, sel `64×64`), dan lolos `tools/validate_asset_pr.py --mode battle_pose` (palet `>= 88%`, edge luma `45–100`, `0 px` magenta).

### Serangan Dasar Per Senjata — Gavin (`mc_cowo`, 6/6) & Grace (`mc_cewe`, 6/6) — **24/24 SHEET SELESAI**

| Senjata | Pose ID (`battle_v2/`) | Grid R & L | Gavin (`mc_cowo`) | Grace (`mc_cewe`) | Overlay Senjata (Dipakai Ulang) | Status |
| :--- | :--- | :---: | :---: | :---: | :--- | :---: |
| **Moonshadow Iaido** (Katana) | `pose_basic_katana_combo` (+`_left`) | `1x8` (`512x64`) | **R+L PASS** (`f7` NB) | **R+L PASS** (`18C-3`) | `mc_cowo_weapon_katana.png` (`256x192`) | **SELESAI** |
| **Ofuda Barrage** (Pistol) | `pose_basic_shoot` (+`_left`) | `1x6` (`384x64`) | **R+L PASS** | **R+L PASS** (`18C-3`) | `mc_cowo_weapon_pistol.png` (`256x192`) | **SELESAI** |
| **Nocturne Greatsword** (Pedang Besi) | `pose_basic_heavy_cleave` (+`_left`) | `1x8` (`512x64`) | **R+L PASS** (`f7` NB) | **R+L PASS** (`18C-3`) | `mc_cowo_weapon_greatsword.png` (`256x192`) | **SELESAI** |
| **Eclipse Slash** (Sabit) | `pose_basic_scythe_sweep` (+`_left`) | `1x8` (`512x64`) | **R+L PASS** | **R+L PASS** (`18C-3`) | `mc_cowo_weapon_scythe.png` (`256x192`) | **SELESAI** |
| **Spirit Lanterns** (Lentera) | `pose_basic_staff_swing` (+`_left`) | `1x6` (`384x64`) | **R+L PASS** | **R+L PASS** (`18C-3`) | `mc_cowo_weapon_lantern.png` (`256x192`) | **SELESAI** |
| **Astral Grimoire** (Buku Sihir) | `pose_basic_book_cast` (+`_left`) | `1x6` (`384x64`) | **R+L PASS** | **R+L PASS** (`18C-3`) | `mc_cowo_weapon_grimoire.png` (`256x192`) | **SELESAI** |

### Skill Katana (`battle_v2/`) — Gavin Selesai (3/3), Grace **TERKUNCI**
- **Gavin (`mc_cowo`):** `pose_iaido_draw` (+`_left`, 4×4 `256x256`), `pose_guard_counter` (+`_left`, 1×8 `512x64`), `pose_spin_whirl` (4×4 `256x256`, prosedural 360°).
- **Grace (`mc_cewe`):** Slot skill `[1][2][3]` tetap **TERKUNCI (3/3)** hingga tahap skill Grace berikutnya.
