# Asset Manifest — Penggantian Aset PIL ke Nano Banana (Nocturne Seal)

Dokumen ini adalah **sumber kebenaran tunggal (*single source of truth*)** bagi kontributor aset prop/decal/tekstur bangunan, pemroses `tools/process_nano_banana_sheet.py`, dan validator otomatis `tools/validate_asset_pr.py`. Seluruh prompt wajib mengikuti **[`docs/nano_banana_batch_plan.md`](nano_banana_batch_plan.md)**.

> **KARAKTER TERKUNCI (Revisi Pasca-Pull):** Seluruh folder `assets/sprites/characters/` dan `assets/sprites/npcs/` **dikunci total berdasarkan folder**. Kelima entri sprite NPC lama telah dihapus dari manifest ini dan tidak lagi termasuk dalam cakupan penggantian aset. Audit aktual kini mencatat **130 berkas PIL non-karakter** yang terbagi bersih ke **4 cabang kerja (0 overlap, 27–40 berkas/cabang)**.

## Ringkasan Pembagian 4 Cabang Seimbang (0 Overlap)

| Cabang Kerja | Pemilik Disarankan | Cakupan Bangunan / Jenis | Total | P1 | P2 | P3 |
| :--- | :--- | :--- | ---: | ---: | ---: | ---: |
| `aset/blacksmith` | Kontributor A | `blacksmith` (23), `shared (api)` (4) | **27** | 3 | 19 | 5 |
| `aset/tavern` | Kontributor B | `tavern` (31: 24 prop/decal + 7 tekstur) | **31** | 5 | 25 | 1 |
| `aset/market-bakery` | Kontributor C | `cottage_se` (16), `market_hall` (14), `apothecary` (1), `house_se` (1) | **32** | 7 | 22 | 3 |
| `aset/library-manor` | Kontributor D | `library` (20), `noble_manor` (20) | **40** | 11 | 29 | 0 |
| **Total** | **4 Kontributor (27–40/orang)** | **Seluruh Aset PIL Bangunan di `TODO.md`** | **130** | **26** | **95** | **9** |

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
