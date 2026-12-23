# Asset Manifest — Penggantian Aset PIL ke Nano Banana (Nocturne Seal)

Dokumen ini adalah **sumber kebenaran tunggal (*single source of truth*)** bagi kontributor aset dan skrip validator otomatis `tools/validate_asset_pr.py`.

> **Catatan Jumlah Aset:** Audit aktual terhadap bagian `TAHAP GANTI ASET NANO BANANA` di `TODO.md` dan berkas di disk menemukan **135 berkas PIL unik** (`129` aset bangunan Tahap 7–12 + `6` aset PIL tambahan dari tahap sebelumnya: `door_apothecary_oak_arched.png`, `stone_knight_exterior.png`, dan 4 lapisan `flame_*.png`), sedikit di atas estimasi awal 128 berkas agar tidak ada satu pun aset sementara yang tertinggal. Seluruh 135 berkas diverifikasi ada di disk dan dipetakan **tanpa tumpang-tindih (*0 overlap*)** ke 4 cabang kerja.

## Ringkasan Pembagian Cabang (Tanpa Konflik Merge)

| Cabang Kerja Disarankan | Cakupan Bangunan / Jenis | Jumlah Berkas | P1 | P2 | P3 |
| :--- | :--- | ---: | ---: | ---: | ---: |
| `aset/npc-sprites` | 5 Sprite NPC PIL (`market_hall`, `library`, `noble_manor`, `blacksmith`, `tavern`) | **5** | 5 | 0 | 0 |
| `aset/market-bakery` | `cottage_se` (16), `market_hall` (14), `apothecary` (1), `house_se` (1) | **32** | 7 | 22 | 3 |
| `aset/library-manor` | `library` (20), `noble_manor` (20) | **40** | 11 | 29 | 0 |
| `aset/tavern-blacksmith` | `blacksmith` (23), `tavern` (31), `shared (api)` (4) | **58** | 8 | 44 | 6 |
| **Total** | **Seluruh Aset PIL Tercatat di `TODO.md`** | **135** | **31** | **95** | **9** |

### Legenda Prioritas
- **P1 (Tinggi):** Sprite NPC (wajib cocok proporsi Kuroha & luma tepi 60–100), papan nama utama (`sign_*`), pintu utama (`door_*`), atap tenda pasar, dan prop fokus hero interior.
- **P2 (Sedang):** Perabot, prop utama interior/eksterior, dan tekstur dinding/lantai/atap seamless `32 px/m`.
- **P3 (Rendah):** Decal lantai/dinding (`decal_*`) dan 4 lapisan api prosedural bersama (`flame_*`).

---

## Tabel Lengkap 135 Aset PIL

| No | Berkas | Ukuran | Bangunan | Kategori | Prioritas | Cabang Disarankan |
| ---: | :--- | :---: | :--- | :--- | :---: | :--- |
| 1 | `assets/sprites/npcs/borin_blacksmith.png` | `128x64` | `blacksmith` | Sprite NPC | **P1** | `aset/npc-sprites` |
| 2 | `assets/sprites/npcs/librarian_aurelia.png` | `128x64` | `library` | Sprite NPC | **P1** | `aset/npc-sprites` |
| 3 | `assets/sprites/npcs/merchant_pip.png` | `128x64` | `market_hall` | Sprite NPC | **P1** | `aset/npc-sprites` |
| 4 | `assets/sprites/npcs/lord_valerian.png` | `128x64` | `noble_manor` | Sprite NPC | **P1** | `aset/npc-sprites` |
| 5 | `assets/sprites/npcs/innkeeper_bram.png` | `128x64` | `tavern` | Sprite NPC | **P1** | `aset/npc-sprites` |
| 6 | `assets/buildings/textures/door_apothecary_oak_arched.png` | `64x64` | `apothecary` | Tekstur | **P1** | `aset/market-bakery` |
| 7 | `assets/buildings/props/sign_bakery_wheat_bread.png` | `64x48` | `cottage_se` | Prop | **P1** | `aset/market-bakery` |
| 8 | `assets/buildings/textures/door_bakery_arched.png` | `64x64` | `cottage_se` | Tekstur | **P1** | `aset/market-bakery` |
| 9 | `assets/buildings/props/prop_market_skewer_cart.png` | `80x80` | `market_hall` | Prop | **P1** | `aset/market-bakery` |
| 10 | `assets/buildings/props/sign_market_scale_lantern.png` | `64x48` | `market_hall` | Prop | **P1** | `aset/market-bakery` |
| 11 | `assets/buildings/textures/door_market_double_gate.png` | `64x64` | `market_hall` | Tekstur | **P1** | `aset/market-bakery` |
| 12 | `assets/buildings/textures/tent_market_patchwork.png` | `64x64` | `market_hall` | Tekstur | **P1** | `aset/market-bakery` |
| 13 | `assets/buildings/props/prop_bakery_bread_basket.png` | `56x56` | `cottage_se` | Prop | **P2** | `aset/market-bakery` |
| 14 | `assets/buildings/props/prop_bakery_cooling_rack.png` | `64x80` | `cottage_se` | Prop | **P2** | `aset/market-bakery` |
| 15 | `assets/buildings/props/prop_bakery_dough_tools.png` | `80x48` | `cottage_se` | Prop | **P2** | `aset/market-bakery` |
| 16 | `assets/buildings/props/prop_bakery_firewood_stack.png` | `64x48` | `cottage_se` | Prop | **P2** | `aset/market-bakery` |
| 17 | `assets/buildings/props/prop_bakery_flour_sack_open.png` | `64x56` | `cottage_se` | Prop | **P2** | `aset/market-bakery` |
| 18 | `assets/buildings/props/prop_bakery_flour_sack_tied.png` | `48x56` | `cottage_se` | Prop | **P2** | `aset/market-bakery` |
| 19 | `assets/buildings/props/prop_bakery_peel.png` | `32x80` | `cottage_se` | Prop | **P2** | `aset/market-bakery` |
| 20 | `assets/buildings/props/prop_bakery_tray_rolls.png` | `64x48` | `cottage_se` | Prop | **P2** | `aset/market-bakery` |
| 21 | `assets/buildings/textures/awning_bakery_stripes.png` | `64x64` | `cottage_se` | Tekstur | **P2** | `aset/market-bakery` |
| 22 | `assets/buildings/textures/plaster_bakery_peeling.png` | `64x64` | `cottage_se` | Tekstur | **P2** | `aset/market-bakery` |
| 23 | `assets/buildings/textures/roof_bakery_brown_shingles.png` | `64x64` | `cottage_se` | Tekstur | **P2** | `aset/market-bakery` |
| 24 | `assets/buildings/textures/stone_knight_exterior.png` | `64x64` | `house_se` | Tekstur | **P2** | `aset/market-bakery` |
| 25 | `assets/buildings/props/prop_market_barrels_sack.png` | `64x56` | `market_hall` | Prop | **P2** | `aset/market-bakery` |
| 26 | `assets/buildings/props/prop_market_bench.png` | `64x40` | `market_hall` | Prop | **P2** | `aset/market-bakery` |
| 27 | `assets/buildings/props/prop_market_bunting_cloth.png` | `80x32` | `market_hall` | Prop | **P2** | `aset/market-bakery` |
| 28 | `assets/buildings/props/prop_market_crates_stack.png` | `64x64` | `market_hall` | Prop | **P2** | `aset/market-bakery` |
| 29 | `assets/buildings/props/prop_market_fabric_rolls.png` | `64x64` | `market_hall` | Prop | **P2** | `aset/market-bakery` |
| 30 | `assets/buildings/props/prop_market_jewelry_scale.png` | `64x56` | `market_hall` | Prop | **P2** | `aset/market-bakery` |
| 31 | `assets/buildings/props/prop_market_spice_baskets.png` | `80x56` | `market_hall` | Prop | **P2** | `aset/market-bakery` |
| 32 | `assets/buildings/props/prop_market_spice_jars.png` | `64x48` | `market_hall` | Prop | **P2** | `aset/market-bakery` |
| 33 | `assets/buildings/textures/canopy_market_stripes.png` | `64x64` | `market_hall` | Tekstur | **P2** | `aset/market-bakery` |
| 34 | `assets/buildings/textures/floor_market_cobble_worn.png` | `64x64` | `market_hall` | Tekstur | **P2** | `aset/market-bakery` |
| 35 | `assets/buildings/props/decal_flour_footprints.png` | `64x128` | `cottage_se` | Decal | **P3** | `aset/market-bakery` |
| 36 | `assets/buildings/props/decal_peeling_brick.png` | `64x64` | `cottage_se` | Decal | **P3** | `aset/market-bakery` |
| 37 | `assets/buildings/props/decal_soot_smudge.png` | `64x64` | `cottage_se` | Decal | **P3** | `aset/market-bakery` |
| 38 | `assets/buildings/props/prop_library_globe.png` | `64x64` | `library` | Prop | **P1** | `aset/library-manor` |
| 39 | `assets/buildings/props/sign_library_open_book.png` | `64x64` | `library` | Prop | **P1** | `aset/library-manor` |
| 40 | `assets/buildings/textures/door_library_mahogany.png` | `64x64` | `library` | Tekstur | **P1** | `aset/library-manor` |
| 41 | `assets/buildings/props/prop_manor_chandelier.png` | `64x64` | `noble_manor` | Prop | **P1** | `aset/library-manor` |
| 42 | `assets/buildings/props/prop_manor_portrait_estate.png` | `64x64` | `noble_manor` | Prop | **P1** | `aset/library-manor` |
| 43 | `assets/buildings/props/prop_manor_portrait_lady.png` | `64x64` | `noble_manor` | Prop | **P1** | `aset/library-manor` |
| 44 | `assets/buildings/props/prop_manor_portrait_lord.png` | `64x64` | `noble_manor` | Prop | **P1** | `aset/library-manor` |
| 45 | `assets/buildings/props/prop_manor_sideboard_silver.png` | `64x64` | `noble_manor` | Prop | **P1** | `aset/library-manor` |
| 46 | `assets/buildings/props/sign_manor_stone_shield.png` | `64x64` | `noble_manor` | Prop | **P1** | `aset/library-manor` |
| 47 | `assets/buildings/props/sign_manor_valerian_crest.png` | `64x64` | `noble_manor` | Prop | **P1** | `aset/library-manor` |
| 48 | `assets/buildings/textures/door_manor_gothic_ebony.png` | `64x64` | `noble_manor` | Tekstur | **P1** | `aset/library-manor` |
| 49 | `assets/buildings/props/prop_library_book_stacks.png` | `64x64` | `library` | Prop | **P2** | `aset/library-manor` |
| 50 | `assets/buildings/props/prop_library_bookshelf_var1.png` | `64x64` | `library` | Prop | **P2** | `aset/library-manor` |
| 51 | `assets/buildings/props/prop_library_bookshelf_var2.png` | `64x64` | `library` | Prop | **P2** | `aset/library-manor` |
| 52 | `assets/buildings/props/prop_library_bookshelf_var3.png` | `64x64` | `library` | Prop | **P2** | `aset/library-manor` |
| 53 | `assets/buildings/props/prop_library_bookshelf_var4.png` | `64x64` | `library` | Prop | **P2** | `aset/library-manor` |
| 54 | `assets/buildings/props/prop_library_catalog_front.png` | `64x64` | `library` | Prop | **P2** | `aset/library-manor` |
| 55 | `assets/buildings/props/prop_library_chair.png` | `64x64` | `library` | Prop | **P2** | `aset/library-manor` |
| 56 | `assets/buildings/props/prop_library_green_lamp.png` | `64x64` | `library` | Prop | **P2** | `aset/library-manor` |
| 57 | `assets/buildings/props/prop_library_lectern.png` | `64x64` | `library` | Prop | **P2** | `aset/library-manor` |
| 58 | `assets/buildings/props/prop_library_rolling_ladder.png` | `64x64` | `library` | Prop | **P2** | `aset/library-manor` |
| 59 | `assets/buildings/props/prop_library_scroll_rack.png` | `64x64` | `library` | Prop | **P2** | `aset/library-manor` |
| 60 | `assets/buildings/props/prop_library_short_shelf.png` | `64x64` | `library` | Prop | **P2** | `aset/library-manor` |
| 61 | `assets/buildings/textures/carpet_library_midnight.png` | `64x64` | `library` | Tekstur | **P2** | `aset/library-manor` |
| 62 | `assets/buildings/textures/dome_library_patina.png` | `64x64` | `library` | Tekstur | **P2** | `aset/library-manor` |
| 63 | `assets/buildings/textures/floor_library_stone_dark.png` | `64x64` | `library` | Tekstur | **P2** | `aset/library-manor` |
| 64 | `assets/buildings/textures/stone_library_fluted.png` | `64x64` | `library` | Tekstur | **P2** | `aset/library-manor` |
| 65 | `assets/buildings/textures/stone_library_ivory.png` | `64x64` | `library` | Tekstur | **P2** | `aset/library-manor` |
| 66 | `assets/buildings/props/prop_manor_candelabra_floor.png` | `64x64` | `noble_manor` | Prop | **P2** | `aset/library-manor` |
| 67 | `assets/buildings/props/prop_manor_exterior_banner.png` | `64x64` | `noble_manor` | Prop | **P2** | `aset/library-manor` |
| 68 | `assets/buildings/props/prop_manor_highback_chair.png` | `64x64` | `noble_manor` | Prop | **P2** | `aset/library-manor` |
| 69 | `assets/buildings/props/prop_manor_leather_armchair.png` | `64x64` | `noble_manor` | Prop | **P2** | `aset/library-manor` |
| 70 | `assets/buildings/props/prop_manor_study_desk.png` | `64x64` | `noble_manor` | Prop | **P2** | `aset/library-manor` |
| 71 | `assets/buildings/props/prop_manor_table_feast.png` | `64x64` | `noble_manor` | Prop | **P2** | `aset/library-manor` |
| 72 | `assets/buildings/props/prop_manor_tapestry_wall.png` | `64x64` | `noble_manor` | Prop | **P2** | `aset/library-manor` |
| 73 | `assets/buildings/textures/carpet_manor_burgundy.png` | `64x64` | `noble_manor` | Tekstur | **P2** | `aset/library-manor` |
| 74 | `assets/buildings/textures/floor_manor_stone_dark.png` | `64x64` | `noble_manor` | Tekstur | **P2** | `aset/library-manor` |
| 75 | `assets/buildings/textures/roof_manor_slate_steep.png` | `64x64` | `noble_manor` | Tekstur | **P2** | `aset/library-manor` |
| 76 | `assets/buildings/textures/stone_manor_dark_warm.png` | `64x64` | `noble_manor` | Tekstur | **P2** | `aset/library-manor` |
| 77 | `assets/buildings/textures/wood_manor_ebony_panel.png` | `64x64` | `noble_manor` | Tekstur | **P2** | `aset/library-manor` |
| 78 | `assets/buildings/props/prop_forge_enhance_anvil.png` | `96x80` | `blacksmith` | Prop | **P1** | `aset/tavern-blacksmith` |
| 79 | `assets/buildings/props/sign_forge_anvil.png` | `64x64` | `blacksmith` | Prop | **P1** | `aset/tavern-blacksmith` |
| 80 | `assets/buildings/textures/door_forge_dutch_oak.png` | `64x64` | `blacksmith` | Tekstur | **P1** | `aset/tavern-blacksmith` |
| 81 | `assets/buildings/props/prop_tavern_chandelier.png` | `96x64` | `tavern` | Prop | **P1** | `aset/tavern-blacksmith` |
| 82 | `assets/buildings/props/prop_tavern_dining_table_a.png` | `112x76` | `tavern` | Prop | **P1** | `aset/tavern-blacksmith` |
| 83 | `assets/buildings/props/prop_tavern_dining_table_b.png` | `112x76` | `tavern` | Prop | **P1** | `aset/tavern-blacksmith` |
| 84 | `assets/buildings/props/sign_tavern_moonlit_tankard.png` | `80x80` | `tavern` | Prop | **P1** | `aset/tavern-blacksmith` |
| 85 | `assets/buildings/textures/door_tavern_moon_oak.png` | `64x64` | `tavern` | Tekstur | **P1** | `aset/tavern-blacksmith` |
| 86 | `assets/buildings/props/prop_forge_anvil_work.png` | `64x64` | `blacksmith` | Prop | **P2** | `aset/tavern-blacksmith` |
| 87 | `assets/buildings/props/prop_forge_bellows.png` | `80x64` | `blacksmith` | Prop | **P2** | `aset/tavern-blacksmith` |
| 88 | `assets/buildings/props/prop_forge_charcoal_decal.png` | `64x64` | `blacksmith` | Prop | **P2** | `aset/tavern-blacksmith` |
| 89 | `assets/buildings/props/prop_forge_coal_heap.png` | `64x48` | `blacksmith` | Prop | **P2** | `aset/tavern-blacksmith` |
| 90 | `assets/buildings/props/prop_forge_ext_tool_rack.png` | `64x64` | `blacksmith` | Prop | **P2** | `aset/tavern-blacksmith` |
| 91 | `assets/buildings/props/prop_forge_grindstone.png` | `64x64` | `blacksmith` | Prop | **P2** | `aset/tavern-blacksmith` |
| 92 | `assets/buildings/props/prop_forge_horseshoes.png` | `64x48` | `blacksmith` | Prop | **P2** | `aset/tavern-blacksmith` |
| 93 | `assets/buildings/props/prop_forge_ingot_stacks.png` | `64x64` | `blacksmith` | Prop | **P2** | `aset/tavern-blacksmith` |
| 94 | `assets/buildings/props/prop_forge_outdoor_anvil.png` | `64x64` | `blacksmith` | Prop | **P2** | `aset/tavern-blacksmith` |
| 95 | `assets/buildings/props/prop_forge_scrap_crate.png` | `64x64` | `blacksmith` | Prop | **P2** | `aset/tavern-blacksmith` |
| 96 | `assets/buildings/props/prop_forge_slack_tub.png` | `64x64` | `blacksmith` | Prop | **P2** | `aset/tavern-blacksmith` |
| 97 | `assets/buildings/props/prop_forge_tool_rack.png` | `96x64` | `blacksmith` | Prop | **P2** | `aset/tavern-blacksmith` |
| 98 | `assets/buildings/props/prop_forge_water_barrel.png` | `64x64` | `blacksmith` | Prop | **P2** | `aset/tavern-blacksmith` |
| 99 | `assets/buildings/textures/brick_forge_scorched.png` | `64x64` | `blacksmith` | Tekstur | **P2** | `aset/tavern-blacksmith` |
| 100 | `assets/buildings/textures/dais_forge_rune_ring.png` | `64x64` | `blacksmith` | Tekstur | **P2** | `aset/tavern-blacksmith` |
| 101 | `assets/buildings/textures/floor_forge_flagstone.png` | `64x64` | `blacksmith` | Tekstur | **P2** | `aset/tavern-blacksmith` |
| 102 | `assets/buildings/textures/roof_forge_soot_dark.png` | `64x64` | `blacksmith` | Tekstur | **P2** | `aset/tavern-blacksmith` |
| 103 | `assets/buildings/textures/stone_forge_soot.png` | `64x64` | `blacksmith` | Tekstur | **P2** | `aset/tavern-blacksmith` |
| 104 | `assets/buildings/textures/wood_forge_charred.png` | `64x64` | `blacksmith` | Tekstur | **P2** | `aset/tavern-blacksmith` |
| 105 | `assets/buildings/props/prop_tavern_bar_kegs.png` | `96x64` | `tavern` | Prop | **P2** | `aset/tavern-blacksmith` |
| 106 | `assets/buildings/props/prop_tavern_bar_stool.png` | `48x56` | `tavern` | Prop | **P2** | `aset/tavern-blacksmith` |
| 107 | `assets/buildings/props/prop_tavern_bard_lute.png` | `64x64` | `tavern` | Prop | **P2** | `aset/tavern-blacksmith` |
| 108 | `assets/buildings/props/prop_tavern_booth_set.png` | `96x72` | `tavern` | Prop | **P2** | `aset/tavern-blacksmith` |
| 109 | `assets/buildings/props/prop_tavern_bottle_shelf.png` | `96x64` | `tavern` | Prop | **P2** | `aset/tavern-blacksmith` |
| 110 | `assets/buildings/props/prop_tavern_candle_cluster.png` | `48x48` | `tavern` | Prop | **P2** | `aset/tavern-blacksmith` |
| 111 | `assets/buildings/props/prop_tavern_cauldron.png` | `64x64` | `tavern` | Prop | **P2** | `aset/tavern-blacksmith` |
| 112 | `assets/buildings/props/prop_tavern_chalkboard.png` | `64x64` | `tavern` | Prop | **P2** | `aset/tavern-blacksmith` |
| 113 | `assets/buildings/props/prop_tavern_firewood.png` | `64x56` | `tavern` | Prop | **P2** | `aset/tavern-blacksmith` |
| 114 | `assets/buildings/props/prop_tavern_ledger_desk.png` | `64x64` | `tavern` | Prop | **P2** | `aset/tavern-blacksmith` |
| 115 | `assets/buildings/props/prop_tavern_luggage_trunk.png` | `64x56` | `tavern` | Prop | **P2** | `aset/tavern-blacksmith` |
| 116 | `assets/buildings/props/prop_tavern_moon_banner.png` | `64x80` | `tavern` | Prop | **P2** | `aset/tavern-blacksmith` |
| 117 | `assets/buildings/props/prop_tavern_potted_herb.png` | `48x56` | `tavern` | Prop | **P2** | `aset/tavern-blacksmith` |
| 118 | `assets/buildings/props/prop_tavern_tankard_tray.png` | `64x48` | `tavern` | Prop | **P2** | `aset/tavern-blacksmith` |
| 119 | `assets/buildings/props/prop_tavern_terrace_bench.png` | `80x56` | `tavern` | Prop | **P2** | `aset/tavern-blacksmith` |
| 120 | `assets/buildings/props/prop_tavern_terrace_kegs.png` | `64x64` | `tavern` | Prop | **P2** | `aset/tavern-blacksmith` |
| 121 | `assets/buildings/props/prop_tavern_terrace_lantern.png` | `48x64` | `tavern` | Prop | **P2** | `aset/tavern-blacksmith` |
| 122 | `assets/buildings/props/prop_tavern_understair_kegs.png` | `80x64` | `tavern` | Prop | **P2** | `aset/tavern-blacksmith` |
| 123 | `assets/buildings/props/prop_tavern_wall_sconce.png` | `48x56` | `tavern` | Prop | **P2** | `aset/tavern-blacksmith` |
| 124 | `assets/buildings/textures/floor_tavern_oak_planks.png` | `64x64` | `tavern` | Tekstur | **P2** | `aset/tavern-blacksmith` |
| 125 | `assets/buildings/textures/plaster_tavern_warm_muted.png` | `64x64` | `tavern` | Tekstur | **P2** | `aset/tavern-blacksmith` |
| 126 | `assets/buildings/textures/roof_tavern_cedar_shingle.png` | `64x64` | `tavern` | Tekstur | **P2** | `aset/tavern-blacksmith` |
| 127 | `assets/buildings/textures/rug_tavern_dining.png` | `64x64` | `tavern` | Tekstur | **P2** | `aset/tavern-blacksmith` |
| 128 | `assets/buildings/textures/stone_tavern_hearth_cobble.png` | `64x64` | `tavern` | Tekstur | **P2** | `aset/tavern-blacksmith` |
| 129 | `assets/buildings/textures/wood_tavern_oak_dark.png` | `64x64` | `tavern` | Tekstur | **P2** | `aset/tavern-blacksmith` |
| 130 | `assets/buildings/props/decal_forge_soot_arch.png` | `64x48` | `blacksmith` | Decal | **P3** | `aset/tavern-blacksmith` |
| 131 | `assets/buildings/props/flame_ember_bed.png` | `64x32` | `shared (api)` | Prop (Api) | **P3** | `aset/tavern-blacksmith` |
| 132 | `assets/buildings/props/flame_organic_core.png` | `128x32` | `shared (api)` | Prop (Api) | **P3** | `aset/tavern-blacksmith` |
| 133 | `assets/buildings/props/flame_organic_mid.png` | `128x32` | `shared (api)` | Prop (Api) | **P3** | `aset/tavern-blacksmith` |
| 134 | `assets/buildings/props/flame_organic_outer.png` | `128x32` | `shared (api)` | Prop (Api) | **P3** | `aset/tavern-blacksmith` |
| 135 | `assets/buildings/props/decal_tavern_ale_spill.png` | `64x64` | `tavern` | Decal | **P3** | `aset/tavern-blacksmith` |
