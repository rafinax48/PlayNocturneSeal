# Nocturne Seal

An open-source **HD-2D (2.5D) Dark Occult Action-RPG** built in **Godot 4** (`GL Compatibility` / OpenGL 3.3). *Nocturne Seal* blends atmospheric 3D pixel-textured medieval architecture with 2D pixel-art character sprites, manual-aim occult combat, a fully enterable moonlit capital hub, and automated performance/QA tooling.

---

## Key Features

### Moonlit Medieval Capital Hub (12 Enterable Buildings)
Explore a nocturnal medieval town where every building features a distinct architectural silhouette, custom 32 px/m pixel-art textures, a dedicated cutaway 3D interior, and interactive NPCs:

| Building ID | Location | NPC & Role |
| :--- | :--- | :--- |
| `guild_hall` | Adventurer's Guild Hall | **Aldric** — Guild quests, bounties & Guild Rank Card progression |
| `blacksmith` | Blacksmith Forge | **Borin** — Equipment enhancement forge |
| `armory` | Royal Armory | **Seraphina** — Weapon shop & armory |
| `apothecary` | Alchemist Apothecary | **Vespera** — Potion & elixir shop |
| `tavern` | The Moonlit Tankard | **Brenna** — Innkeeper & tavern hall (+ Hana) |
| `library` | Royal Library & Archive | **Aurel** — Royal librarian & archive lore |
| `noble_manor` | Noble Manor House | **Lord Valerian** — Noble estate & lore |
| `market_hall` | Night Market Hall | **Pip** — Traveling night-market merchant |
| `cottage_sw` | Pondok Botani | **Nona** — Herbalist cottage & glasshouse conservatory |
| `house_sw` | Rumah Kerajinan | **Mira** — Woodcraft, weaving & pottery atelier |
| `house_se` | Rumah Ksatria | **Sir Rowan** — Retired knight's training hall & barracks |
| `cottage_se` | Toko Roti Malam Ottilie | **Ottilie** — Night bakery with domed brick oven |

### Manual-Aim Dark Occult Dungeon (10 Stages)
- Enter the **Shrine Dungeon Gate** from the capital plaza to challenge **10 progressive stages** with distinct enemy waves, stage visuals, and audio.
- **Manual aiming** combat with multiple occult weapons (`ofuda_barrage_weapon`, `eclipse_slash_weapon`, `spirit_lanterns_weapon`, `basic_attack_3d`), status effects, hitboxes/hurtboxes, and object pooling via `PoolManager`.
- Earn gold and complete Guild Rank missions to unlock higher-tier quests and upgrade gear.

### Performance & Automated QA Engineering (`GL Compatibility`)
- **Non-destructive runtime static batching** (`BuildingPerfOptimizer`) merges per-material building geometry at load time while preserving modular GDScript building builders, achieving **~58–60 FPS** (`<= 450` draw calls) in the 12-building hub and **60 FPS** across all 12 interiors on integrated AMD Radeon graphics.
- **Strict OpenGL 3.3 lighting compliance**: every exterior and interior mesh stays within the `<= 8 OmniLight3D` per-mesh hardware limit (verified statically and across multi-lap town walks).
- **Reusable automated QA & stress harness** (`tools/audit_master_qa.gd`): enforces VSync 60 Hz benchmarking, verifies all 12 `ReturnAnchor` door transitions, tests all 12 NPC dialogues & modals, checks per-mesh light counts, and runs a **100-cycle random enter/exit memory endurance test** (`0` orphan nodes, flat static memory).

---

## Project Architecture

```text
PlayNocturneSeal/
├── autoload/           # Global singletons: EventBus, GameManager, PlayerProgress, PoolManager, AudioManager
├── components/         # Reusable combat/gameplay components (Health, Hitbox, Hurtbox, StatusEffect)
├── data/               # JSON/resource definitions for NPCs, quests, stages, shops, and items
├── docs/               # Architectural reference specs & elevation/floorplan diagrams
├── entities/           # Player (Kuroha), NPCs, enemies, projectiles, and pickups
├── scenes/buildings/   # 12 modular 3D exterior/interior builders + shared standards & optimizer
├── stages/             # Kingdom Lobby (3D capital), Building Interior loader, and Shrine Dungeon stages
├── systems/            # HD2DCamera3D, WaveSpawner3D, UpgradeSystem, floating damage
├── tools/              # Automated Godot QA harnesses (audit_master_qa.gd) & Python asset/report scripts
├── ui/                 # Main menu, HUD, Guild Card, shop/enhance/dialogue/pause/clear modals
├── weapons/            # Modular weapon base and occult weapon implementations
└── TODO.md             # Active polish checklist & asset replacement roadmap
```

---

## Getting Started

### Requirements
- **Godot Engine 4.7+** (tested on **Godot 4.7.2.stable**, `GL Compatibility` renderer)
- *(Optional)* **Python 3.10+** with Pillow / PyMuPDF for running asset pipeline and QA report scripts in `tools/`

### Running the Game
1. Clone the repository:
   ```bash
   git clone https://github.com/rafinax48/PlayNocturneSeal.git
   cd PlayNocturneSeal
   ```
2. Open `project.godot` in Godot 4 and press **F5** (or run `Play_Nocturne_Seal.bat` / `Open_Editor.bat` on Windows).

### Controls
- **Move:** `W A S D` / Arrow Keys
- **Interact / Enter & Exit Building:** `E` or `Space`
- **Guild Rank Card:** `C`
- **Aim & Attack (Dungeon):** Mouse cursor + Left Click
- **Menu / Pause:** `Esc`

---

## Running the Automated QA Suite

Run the master QA harness safely without modifying your local save file (`NOCTURNE_NO_SAVE=1`):

```powershell
$env:NOCTURNE_NO_SAVE='1'
$env:MEASURE_PERF='1'
$env:FULL_CHECK='1'
$env:STRESS_100='1'
godot --path . res://tools/audit_master_qa.tscn --resolution 1280x720
```

This executes uniform exterior/interior verification, 60 Hz FPS/draw-call profiling, per-mesh lighting checks (`<= 8` lights/mesh), 12/12 `ReturnAnchor` + NPC/modal checks, and the 100-cycle enter/exit memory endurance test.

---

## Roadmap & Active Development

Development is tracked transparently in [`TODO.md`](TODO.md) and architectural notes in [`docs/`](docs/):
- [x] Core occult combat loop, 10 dungeon stages, Guild Rank system, and shops
- [x] Full architectural overhaul of all 12 capital buildings (exteriors + cutaway interiors)
- [x] GL Compatibility lighting audit (`<= 8` lights/mesh), performance optimization (`>= 58 FPS`), and anti-slop detail polish
- [ ] Higher-detail pixel-art sprite/prop pass and advanced combat abilities
- [ ] Final QA pass, audio polish, and playable release builds

---

## Author

Built by **Rafi Satya Prayoga** ([@rafinax48](https://github.com/rafinax48)).
